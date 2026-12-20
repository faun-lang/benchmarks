// Camera pipe: turn a generated Bayer raw image into sharpened 8-bit colour.
const std = @import("std");

// The colour matrix at 3700 K in Q8.8, each row's offset last.
const matrix = [3][4]i32{
    .{ 548, -103, 7, -10220 },
    .{ -96, 373, 61, -7254 },
    .{ -30, -260, 882, -5562 },
};

fn nextRandom(state: *u64) u64 {
    state.* +%= 0x9e3779b97f4a7c15;
    var z = state.*;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

// Smooth gradients in tiles, mosaiced green-red over blue-green, with noise and hot pixels.
fn generate(gpa: std.mem.Allocator, n: usize) ![]u16 {
    const raw = try gpa.alloc(u16, n * n);
    var state: u64 = 0;
    for (0..n) |y| {
        for (0..n) |x| {
            var base = if (x % 2 == y % 2)
                32 + 768 * y / n
            else if (y % 2 == 0)
                32 + 768 * x / n
            else
                32 + 384 * (x + y) / n;
            if ((x / 32 + y / 32) % 2 == 1) base += 160;
            const r = nextRandom(&state);
            raw[y * n + x] = if (r >> 54 == 0) 1023 else @intCast(base + r % 64);
        }
    }
    return raw;
}

fn avg(a: i32, b: i32) i32 {
    return @divTrunc(a + b + 1, 2);
}

// Each raw pixel no brighter than the brightest of its four neighbours of the same colour.
fn suppressed(raw: []const u16, n: usize, x: usize, y: usize) u16 {
    const i = y * n + x;
    const brightest = @max(raw[i - 2], raw[i + 2], raw[i - 2 * n], raw[i + 2 * n]);
    return @min(raw[i], brightest);
}

// Green at red or blue sites, along whichever direction changes least.
fn green(along: i32, along_next: i32, across: i32, across_next: i32) u16 {
    if (@abs(across - across_next) < @abs(along - along_next)) return @intCast(avg(across, across_next));
    return @intCast(avg(along, along_next));
}

// Gamma 2 and contrast 50, for black at 25 and white at 1023.
fn makeCurve() [1024]u8 {
    const b = 2 - @sqrt(@as(f64, 2));
    const a = 2 - 2 * b;
    var curve: [1024]u8 = @splat(0);
    for (26..1024) |v| {
        const g = @sqrt(@as(f64, @floatFromInt(v - 25)) / 998);
        const z = if (g > 0.5) blk: {
            const h = 1 - g;
            break :blk 1 - (a * h * h + b * h);
        } else a * g * g + b * g;
        curve[v] = @intFromFloat(z * 255 + 0.5);
    }
    return curve;
}

// Colour-correct a demosaiced pixel and look each channel up in the curve.
fn put(curve: *const [1024]u8, out: []u8, r: i32, g: i32, b: i32) void {
    for (matrix, 0..) |row, c| {
        const v = (row[3] + row[0] * r + row[1] * g + row[2] * b) >> 8;
        out[c] = curve[@intCast(std.math.clamp(v, 0, 1023))];
    }
}

fn at(plane: []const u16, i: usize) i32 {
    return plane[i];
}

// A pixel blurred [1 2 1] with those above and below it.
fn blurred(image: []const u8, m: usize, i: usize) i32 {
    return avg(avg(image[i - 3 * m], image[i + 3 * m]), image[i]);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1024", 10);
    const raw = try generate(gpa, n);
    defer gpa.free(raw);

    const p = (n - 4) / 2;
    const gr = try gpa.alloc(u16, p * p);
    defer gpa.free(gr);
    const rr = try gpa.alloc(u16, p * p);
    defer gpa.free(rr);
    const bb = try gpa.alloc(u16, p * p);
    defer gpa.free(bb);
    const gb = try gpa.alloc(u16, p * p);
    defer gpa.free(gb);
    for (0..p) |y| {
        for (0..p) |x| {
            const i = y * p + x;
            const rx = 2 * x + 2;
            const ry = 2 * y + 2;
            gr[i] = suppressed(raw, n, rx, ry);
            rr[i] = suppressed(raw, n, rx + 1, ry);
            bb[i] = suppressed(raw, n, rx, ry + 1);
            gb[i] = suppressed(raw, n, rx + 1, ry + 1);
        }
    }

    const g_r = try gpa.alloc(u16, p * p);
    defer gpa.free(g_r);
    const g_b = try gpa.alloc(u16, p * p);
    defer gpa.free(g_b);
    @memset(g_r, 0);
    @memset(g_b, 0);
    for (1..p - 1) |y| {
        for (1..p - 1) |x| {
            const i = y * p + x;
            g_r[i] = green(gb[i - p], gb[i], gr[i + 1], gr[i]);
            g_b[i] = green(gr[i + p], gr[i], gb[i - 1], gb[i]);
        }
    }

    const curve = makeCurve();
    const m = n - 12;
    const image = try gpa.alloc(u8, m * m * 3);
    defer gpa.free(image);
    for (2..p - 2) |y| {
        for (2..p - 2) |x| {
            const i = y * p + x;
            const r_gr = at(gr, i) - avg(at(g_r, i), at(g_r, i - 1)) + avg(at(rr, i - 1), at(rr, i));
            const b_gr = at(gr, i) - avg(at(g_b, i), at(g_b, i - p)) + avg(at(bb, i), at(bb, i - p));
            const r_gb = at(gb, i) - avg(at(g_r, i), at(g_r, i + p)) + avg(at(rr, i), at(rr, i + p));
            const b_gb = at(gb, i) - avg(at(g_b, i), at(g_b, i + 1)) + avg(at(bb, i), at(bb, i + 1));

            const down_left = i + p - 1;
            const r_b = if (@abs(at(rr, i) - at(rr, down_left)) < @abs(at(rr, i - 1) - at(rr, i + p)))
                at(g_b, i) - avg(at(g_r, i), at(g_r, down_left)) + avg(at(rr, i), at(rr, down_left))
            else
                at(g_b, i) - avg(at(g_r, i - 1), at(g_r, i + p)) + avg(at(rr, i - 1), at(rr, i + p));
            const up_right = i - p + 1;
            const b_r = if (@abs(at(bb, i) - at(bb, up_right)) < @abs(at(bb, i + 1) - at(bb, i - p)))
                at(g_r, i) - avg(at(g_b, i), at(g_b, up_right)) + avg(at(bb, i), at(bb, up_right))
            else
                at(g_r, i) - avg(at(g_b, i + 1), at(g_b, i - p)) + avg(at(bb, i + 1), at(bb, i - p));

            const top = ((2 * y - 4) * m + 2 * x - 4) * 3;
            const bottom = top + 3 * m;
            put(&curve, image[top..], r_gr, at(gr, i), b_gr);
            put(&curve, image[top + 3 ..], at(rr, i), at(g_r, i), b_r);
            put(&curve, image[bottom..], r_b, at(g_b, i), at(bb, i));
            put(&curve, image[bottom + 3 ..], r_gb, at(gb, i), b_gb);
        }
    }

    // Sharpen by the image less its [1 2 1] blur, and sum and hash what comes out.
    var sums = [3]u64{ 0, 0, 0 };
    var hash: u64 = 0xcbf29ce484222325;
    for (1..m - 1) |y| {
        for (1..m - 1) |x| {
            for (0..3) |c| {
                const i = (y * m + x) * 3 + c;
                const unsharp = avg(avg(blurred(image, m, i - 3), blurred(image, m, i + 3)), blurred(image, m, i));
                const v: u64 = @intCast(std.math.clamp(2 * @as(i32, image[i]) - unsharp, 0, 255));
                sums[c] += v;
                hash = (hash ^ v) *% 0x100000001b3;
            }
        }
    }

    var buffer: [128]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {} {}\n{}\n", .{ sums[0], sums[1], sums[2], hash });
    try stdout.interface.flush();
}
