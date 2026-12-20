// NL-means: denoise an image, each pixel the mean of those around it weighted by how alike their patches are.
const std = @import("std");

// Offsets and patches both reach 3 pixels each way: a 7 by 7 window, 7 by 7 patches.
const radius = 3;
const side = 2 * radius + 1;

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

fn pixel(image: []const f64, n: usize, x: isize, y: isize) f64 {
    const last: isize = @intCast(n - 1);
    const row: usize = @intCast(std.math.clamp(y, 0, last));
    const column: usize = @intCast(std.math.clamp(x, 0, last));
    return image[row * n + column];
}

// Near exp(-distance / 0.7): (1 - distance / 180) to the 256th power, by squaring eight times.
fn weight(distance: f64) f64 {
    var w = 1 - distance / 180;
    if (w < 0) return 0;
    for (0..8) |_| w *= w;
    return w;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "512", 10);

    var random: SplitMix64 = .{ .state = 42 };
    const image = try gpa.alloc(f64, n * n);
    defer gpa.free(image);
    for (0..n) |y| {
        for (0..n) |x| {
            const ramp = @as(f64, @floatFromInt(x + y)) / @as(f64, @floatFromInt(2 * n));
            image[y * n + x] = 0.75 * ramp + 0.25 * random.uniform();
        }
    }

    const p = n + side - 1;
    const differences = try gpa.alloc(f64, p * p);
    defer gpa.free(differences);
    const columns = try gpa.alloc(f64, n * p);
    defer gpa.free(columns);
    const sums = try gpa.alloc(f64, n * n);
    defer gpa.free(sums);
    const weights = try gpa.alloc(f64, n * n);
    defer gpa.free(weights);
    @memset(sums, 0);
    @memset(weights, 0);

    var dy: isize = -radius;
    while (dy <= radius) : (dy += 1) {
        var dx: isize = -radius;
        while (dx <= radius) : (dx += 1) {
            for (0..p) |y| {
                for (0..p) |x| {
                    const sx = @as(isize, @intCast(x)) - radius;
                    const sy = @as(isize, @intCast(y)) - radius;
                    const d = pixel(image, n, sx, sy) - pixel(image, n, sx + dx, sy + dy);
                    differences[y * p + x] = d * d;
                }
            }
            for (0..n) |y| {
                for (0..p) |x| {
                    var sum: f64 = 0;
                    for (0..side) |t| sum += differences[(y + t) * p + x];
                    columns[y * p + x] = sum;
                }
            }
            for (0..n) |y| {
                for (0..n) |x| {
                    var distance: f64 = 0;
                    for (columns[y * p + x ..][0..side]) |c| distance += c;
                    const w = weight(distance);
                    sums[y * n + x] += w * pixel(image, n, @as(isize, @intCast(x)) + dx, @as(isize, @intCast(y)) + dy);
                    weights[y * n + x] += w;
                }
            }
        }
    }

    var sum: i64 = 0;
    for (sums, weights) |s, w| sum += @intFromFloat(s / w * 255 + 0.5);

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{}\n", .{sum});
    try stdout.interface.flush();
}
