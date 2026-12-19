// IIR blur: blur a colour image by a first-order recursive filter run down
// and back up its columns, then its rows, after Halide's apps/iir_blur (MIT),
// over a window of a taller image that moves down a row each round.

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

const rounds = 12;

// The plane `in`, `w` by `h`, blurred down its columns into `blur` and
// written transposed into `out`, `h` by `w`.
fn blurColsTranspose(in: []const f32, w: usize, h: usize, alpha: f32, blur: []f32, out: []f32) void {
    @memcpy(blur[0..w], in[0..w]);
    for (1..h) |y| {
        for (0..w) |x| blur[y * w + x] = (1 - alpha) * blur[(y - 1) * w + x] + alpha * in[y * w + x];
    }
    var y = h - 1;
    while (y > 0) {
        y -= 1;
        for (0..w) |x| blur[y * w + x] = (1 - alpha) * blur[(y + 1) * w + x] + alpha * blur[y * w + x];
    }
    for (0..h) |row| {
        for (0..w) |x| out[x * h + row] = blur[row * w + x];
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
    const blur = try gpa.alloc(f32, n);
    defer gpa.free(blur);
    const across = try gpa.alloc(f32, n);
    defer gpa.free(across);
    const output = try gpa.alloc(f32, n);
    defer gpa.free(output);
    const alpha: f32 = 0.5;
    // Each output value, in millionths, cut to a whole number and summed.
    var checksum: i64 = 0;
    for (0..rounds) |round| {
        for (0..3) |c| {
            const plane = input[c * stride + round * w ..][0..n];
            blurColsTranspose(plane, w, h, alpha, blur, across);
            blurColsTranspose(across, h, w, alpha, blur, output);
            for (output) |v| checksum += @intFromFloat(v * 1000000.0);
        }
    }

    var buf: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    try out.print("{d}\n{d}\n", .{ w, checksum });
    try out.flush();
}
