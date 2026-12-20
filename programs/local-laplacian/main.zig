// Local Laplacian: bring out an image's detail with Laplacian pyramids at eight intensity levels.
const std = @import("std");

const levels = 8;
const depth = 8;

const SplitMix64 = struct {
    state: u64,

    fn next(s: *SplitMix64) u64 {
        s.state +%= 0x9e3779b97f4a7c15;
        var z = s.state;
        z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
        z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
        return z ^ (z >> 31);
    }

    fn uniform(s: *SplitMix64) f64 {
        const bits: f64 = @floatFromInt(s.next() >> 11);
        return bits / 9007199254740992.0;
    }
};

fn clamp(i: isize, n: usize) usize {
    return @intCast(std.math.clamp(i, 0, @as(isize, @intCast(n)) - 1));
}

// The other coarse pixel that fine pixel `i` lies between: the next for an odd `i`, the one before for an even one.
fn far(i: usize) isize {
    const half: isize = @intCast(i / 2);
    return if (i % 2 == 1) half + 1 else half - 1;
}

// An image `n` across, filtered by [1 3 3 1] / 8 down its columns and then along its rows, keeping every other pixel.
fn downsample(gpa: std.mem.Allocator, f: []const f64, n: usize) ![]f64 {
    const m = (n + 1) / 2;
    const rows = try gpa.alloc(f64, m * n);
    defer gpa.free(rows);
    for (0..m) |y| {
        const twice: isize = @intCast(2 * y);
        const a = clamp(twice - 1, n) * n;
        const b = clamp(twice, n) * n;
        const c = clamp(twice + 1, n) * n;
        const d = clamp(twice + 2, n) * n;
        for (0..n) |x| {
            rows[y * n + x] = (f[a + x] + 3 * (f[b + x] + f[c + x]) + f[d + x]) / 8;
        }
    }
    const out = try gpa.alloc(f64, m * m);
    for (0..m) |y| {
        const row = rows[y * n .. (y + 1) * n];
        for (0..m) |x| {
            const twice: isize = @intCast(2 * x);
            out[y * m + x] = (row[clamp(twice - 1, n)] + 3 * (row[clamp(twice, n)] + row[clamp(twice + 1, n)]) + row[clamp(twice + 2, n)]) / 8;
        }
    }
    return out;
}

// An image `m` across, stretched to `n` across along its rows and then down its columns.
fn upsample(gpa: std.mem.Allocator, c: []const f64, m: usize, n: usize) ![]f64 {
    const rows = try gpa.alloc(f64, n * m);
    defer gpa.free(rows);
    for (0..m) |y| {
        for (0..n) |x| {
            rows[y * n + x] = 0.75 * c[y * m + x / 2] + 0.25 * c[y * m + clamp(far(x), m)];
        }
    }
    const out = try gpa.alloc(f64, n * n);
    for (0..n) |y| {
        for (0..n) |x| {
            out[y * n + x] = 0.75 * rows[y / 2 * n + x] + 0.25 * rows[clamp(far(y), m) * n + x];
        }
    }
    return out;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1024", 10);
    var sizes: [depth]usize = undefined;
    sizes[0] = n;
    for (1..depth) |j| sizes[j] = (sizes[j - 1] + 1) / 2;

    var random: SplitMix64 = .{ .state = 42 };
    const gray = try gpa.alloc(f64, n * n);
    for (0..n) |y| {
        for (0..n) |x| {
            const ramp = @as(f64, @floatFromInt(x + y)) / @as(f64, @floatFromInt(2 * n));
            gray[y * n + x] = 0.75 * ramp + 0.25 * random.uniform();
        }
    }

    const span = 256 * (levels - 1);
    var remap: [2 * span + 1]f64 = undefined;
    for (&remap, 0..) |*r, i| {
        const t = (@as(f64, @floatFromInt(i)) - span) / 256;
        r.* = t / (1 + t * t) / (levels - 1);
    }

    var input: [depth][]f64 = undefined;
    var output: [depth][]f64 = undefined;
    input[0] = gray;
    for (1..depth) |j| input[j] = try downsample(gpa, input[j - 1], sizes[j - 1]);
    for (&output, sizes) |*level, size| {
        level.* = try gpa.alloc(f64, size * size);
        @memset(level.*, 0);
    }
    defer for (input, output) |a, b| {
        gpa.free(a);
        gpa.free(b);
    };

    for (0..levels) |k| {
        var g = try gpa.alloc(f64, n * n);
        for (g, gray) |*v, pixel| {
            const index: usize = @intFromFloat(pixel * (levels - 1) * 256);
            v.* = pixel + remap[index + 256 * (levels - 1 - k)];
        }
        for (0..depth) |j| {
            var coarse: ?[]f64 = null;
            var up: ?[]f64 = null;
            if (j + 1 < depth) {
                coarse = try downsample(gpa, g, sizes[j]);
                up = try upsample(gpa, coarse.?, sizes[j + 1], sizes[j]);
            }
            for (0..sizes[j] * sizes[j]) |i| {
                const detail = if (up) |u| g[i] - u[i] else g[i];
                const level = input[j][i] * (levels - 1);
                const low = @min(@as(usize, @intFromFloat(level)), levels - 2);
                const above = level - @as(f64, @floatFromInt(low));
                if (k == low) {
                    output[j][i] += (1 - above) * detail;
                } else if (k == low + 1) {
                    output[j][i] += above * detail;
                }
            }
            gpa.free(g);
            if (up) |u| gpa.free(u);
            if (coarse) |c| g = c;
        }
    }

    var j: usize = depth - 1;
    while (j > 0) {
        j -= 1;
        const up = try upsample(gpa, output[j + 1], sizes[j + 1], sizes[j]);
        defer gpa.free(up);
        for (output[j], up) |*v, coarse| v.* += coarse;
    }

    var sum: i64 = 0;
    for (output[0]) |v| sum += @intFromFloat(std.math.clamp(v, 0, 1) * 255 + 0.5);

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{}\n", .{sum});
    try stdout.interface.flush();
}
