// Unsharp: sharpen a colour image by its difference from a Gaussian blur of
// its gray, after Halide's apps/unsharp (MIT), over a window of a taller
// image that moves down a row each round.

const std = @import("std");

/// The xorshift64 state after `x`.
fn next(x: u64) u64 {
    var v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    return v;
}

/// The states after a seed, each the next of the one before.
const Stream = struct {
    state: u64,

    fn init(seed: u64) Stream {
        return .{ .state = seed };
    }

    /// The next state.
    fn take(stream: *Stream) u64 {
        stream.state = next(stream.state);
        return stream.state;
    }

    /// The next state, reduced into [0, k).
    fn below(stream: *Stream, k: u64) u64 {
        return stream.take() % k;
    }
};

const rounds = 16;

// Halide's kernel for a sigma of 1.5, exp(-x^2 / (2 sigma^2)) / (sqrt(2 pi) sigma)
// for x from 0 to 3, worked out in floats.
const kernel = [4]f32{ 0.265961498, 0.212965325, 0.109340042, 0.0359939747 };

fn clamped(v: i64, hi: usize) usize {
    return @intCast(std.math.clamp(v, 0, @as(i64, @intCast(hi)) - 1));
}

// The value `d` along from `x` in `row`, those past an end taking the end's.
fn at(row: []const f32, x: usize, d: i64) f32 {
    return row[clamped(@as(i64, @intCast(x)) + d, row.len)];
}

// The sharpened image of the colour planes, each `w` by `h`, into `out`,
// using `gray` and `blur_y` for scratch.
fn unsharp(planes: [3][]const f32, w: usize, h: usize, gray: []f32, blur_y: []f32, out: []f32) void {
    const red, const green, const blue = planes;
    const n = w * h;
    for (gray, red, green, blue) |*g, r, gr, b| g.* = 0.299 * r + 0.587 * gr + 0.114 * b;
    for (0..h) |y| {
        var rows: [7][]const f32 = undefined;
        for (&rows, 0..) |*row, d| row.* = gray[clamped(@as(i64, @intCast(y + d)) - 3, h) * w ..][0..w];
        for (0..w) |x| {
            blur_y[y * w + x] = kernel[0] * rows[3][x] + kernel[1] * (rows[2][x] + rows[4][x]) +
                kernel[2] * (rows[1][x] + rows[5][x]) + kernel[3] * (rows[0][x] + rows[6][x]);
        }
    }
    for (0..h) |y| {
        const row = blur_y[y * w ..][0..w];
        for (0..w) |x| {
            const blur_x = kernel[0] * row[x] + kernel[1] * (at(row, x, -1) + at(row, x, 1)) +
                kernel[2] * (at(row, x, -2) + at(row, x, 2)) +
                kernel[3] * (at(row, x, -3) + at(row, x, 3));
            const i = y * w + x;
            const sharpen = 2 * gray[i] - blur_x;
            const ratio = sharpen / gray[i];
            for (planes, 0..) |plane, c| out[c * n + i] = ratio * plane[i];
        }
    }
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const w = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);
    const h = w;
    // Each colour plane is `rounds` rows taller than a round's window.
    const stride = w * (h + rounds);
    const n = w * h;
    const input = try gpa.alloc(f32, 3 * stride);
    defer gpa.free(input);
    var stream = Stream.init(12345);
    for (input) |*v| v.* = @as(f32, @floatFromInt(stream.below(65535) + 1)) / 65535.0;
    const gray = try gpa.alloc(f32, n);
    defer gpa.free(gray);
    const blur_y = try gpa.alloc(f32, n);
    defer gpa.free(blur_y);
    const output = try gpa.alloc(f32, 3 * n);
    defer gpa.free(output);
    // Each output value, in thousandths, cut to a whole number and summed.
    var checksum: i64 = 0;
    for (0..rounds) |round| {
        var planes: [3][]const f32 = undefined;
        for (&planes, 0..) |*plane, c| plane.* = input[c * stride + round * w ..][0..n];
        unsharp(planes, w, h, gray, blur_y, output);
        for (output) |v| checksum += @intFromFloat(v * 1000.0);
    }

    var buf: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    try out.print("{d}\n{d}\n", .{ w, checksum });
    try out.flush();
}
