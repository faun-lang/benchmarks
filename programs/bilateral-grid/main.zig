// Bilateral grid: smooth an image but not its edges, through a coarse grid of its pixels by place and intensity.
const std = @import("std");

const cell = 8;
const levels = 16;
const depth = 256 / levels + 1;

const SplitMix64 = struct {
    state: u64,

    fn next(s: *SplitMix64) u64 {
        s.state +%= 0x9e3779b97f4a7c15;
        var z = s.state;
        z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
        z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
        return z ^ (z >> 31);
    }
};

const weights = [5]f64{ 1, 4, 6, 4, 1 };

// Each cell of `from` with its neighbours along one axis, weighted 1 4 6 4 1,
// into `to`. Neighbours along the axis are `stride` apart and it is `extent`
// long; cells past its ends count as zero.
fn blur(from: []const f64, to: []f64, stride: usize, extent: usize) void {
    for (to, 0..) |*c, i| {
        const at = i / stride % extent;
        var sum: f64 = 0;
        for (weights, 0..) |weight, k| {
            if (at + k >= 2 and at + k < extent + 2) sum += weight * from[i + k * stride - 2 * stride];
        }
        c.* = sum;
    }
}

// Blurs `grid` along intensity, across and down into `blurred`, overwriting
// `grid` on the way.
fn blurGrid(grid: []f64, blurred: []f64, width: usize) void {
    blur(grid, blurred, 1, depth);
    blur(blurred, grid, depth, width);
    blur(grid, blurred, depth * width, width);
}

fn lerp(a: f64, b: f64, t: f64) f64 {
    return a + (b - a) * t;
}

fn fraction(a: usize, b: usize) f64 {
    return @as(f64, @floatFromInt(a % b)) / @as(f64, @floatFromInt(b));
}

// The grid at pixel (x, y) of intensity k, between the eight cells around it.
fn sample(grid: []const f64, width: usize, x: usize, y: usize, k: usize) f64 {
    const i = ((y / cell) * width + x / cell) * depth + k / levels;
    const across = depth;
    const down = width * depth;
    const tx = fraction(x, cell);
    const ty = fraction(y, cell);
    const tz = fraction(k, levels);
    const low = lerp(lerp(grid[i], grid[i + across], tx), lerp(grid[i + down], grid[i + down + across], tx), ty);
    const high = lerp(lerp(grid[i + 1], grid[i + 1 + across], tx), lerp(grid[i + 1 + down], grid[i + 1 + down + across], tx), ty);
    return lerp(low, high, tz);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1024", 10);

    var random: SplitMix64 = .{ .state = 42 };
    const image = try gpa.alloc(u8, n * n);
    defer gpa.free(image);
    for (0..n) |y| {
        for (0..n) |x| {
            const square: i64 = @intCast((x / 32 + y / 32) % 2 * 128);
            const value = @as(i64, @intCast((x + y) * 96 / n)) + square + @as(i64, @intCast(random.next() >> 59)) - 16;
            image[y * n + x] = @intCast(std.math.clamp(value, 0, 255));
        }
    }

    const width = n / cell + 2;
    const cells = width * width * depth;
    const sums = try gpa.alloc(f64, cells);
    defer gpa.free(sums);
    const counts = try gpa.alloc(f64, cells);
    defer gpa.free(counts);
    @memset(sums, 0);
    @memset(counts, 0);
    for (0..n) |y| {
        for (0..n) |x| {
            const k: usize = image[y * n + x];
            const i = ((y + cell / 2) / cell * width + (x + cell / 2) / cell) * depth + (k + levels / 2) / levels;
            sums[i] += @floatFromInt(k);
            counts[i] += 1;
        }
    }
    const blurred_sums = try gpa.alloc(f64, cells);
    defer gpa.free(blurred_sums);
    const blurred_counts = try gpa.alloc(f64, cells);
    defer gpa.free(blurred_counts);
    blurGrid(sums, blurred_sums, width);
    blurGrid(counts, blurred_counts, width);

    var total: i64 = 0;
    var change: u64 = 0;
    for (0..n) |y| {
        for (0..n) |x| {
            const k: i64 = image[y * n + x];
            const smoothed = sample(blurred_sums, width, x, y, @intCast(k)) / sample(blurred_counts, width, x, y, @intCast(k));
            const rounded: i64 = @intFromFloat(smoothed + 0.5);
            total += rounded;
            change += @abs(rounded - k);
        }
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {}\n", .{ total, change });
    try stdout.interface.flush();
}
