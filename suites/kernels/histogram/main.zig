// Histogram: equalize the brightness of a colour image of bytes by its
// histogram, keeping its colour, after Halide's apps/hist (MIT), over a
// window of a taller image that moves down a row each round.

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

fn clamp(v: f32) f32 {
    return std.math.clamp(v, 0, 255);
}

fn float(v: anytype) f32 {
    return @floatFromInt(v);
}

// The colour planes, each `w` by `h`, equalized into `out`, using `luma`
// for scratch.
fn equalize(planes: [3][]const u8, w: usize, h: usize, luma: []f32, out: []u8) void {
    const red, const green, const blue = planes;
    const n = w * h;
    var hist = [_]i32{0} ** 256;
    for (luma, red, green, blue) |*y, r, g, b| {
        y.* = 0.299 * float(r) + 0.587 * float(g) + 0.114 * float(b);
        hist[@intFromFloat(clamp(y.*))] += 1;
    }
    var cdf: [256]i32 = undefined;
    cdf[0] = hist[0];
    for (1..256) |b| cdf[b] = cdf[b - 1] + hist[b];
    const scale = 255.0 / float(h * w);
    for (0..n) |i| {
        const y = luma[i];
        const cr = (float(red[i]) - y) * 0.713 + 128;
        const cb = (float(blue[i]) - y) * 0.564 + 128;
        const bin: u8 = @intFromFloat(clamp(y));
        const eq = clamp(float(cdf[bin]) * scale);
        out[i] = @intFromFloat(clamp(eq + (cr - 128) * 1.4));
        out[n + i] = @intFromFloat(clamp(eq - 0.343 * (cb - 128) - 0.711 * (cr - 128)));
        out[2 * n + i] = @intFromFloat(clamp(eq + 1.765 * (cb - 128)));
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
    const input = try gpa.alloc(u8, 3 * stride);
    defer gpa.free(input);
    var stream = Stream.init(12345);
    for (input) |*v| v.* = @intCast(stream.below(256));
    const luma = try gpa.alloc(f32, n);
    defer gpa.free(luma);
    const output = try gpa.alloc(u8, 3 * n);
    defer gpa.free(output);
    // The sum of every byte of every round's output.
    var checksum: i64 = 0;
    for (0..rounds) |round| {
        var planes: [3][]const u8 = undefined;
        for (&planes, 0..) |*plane, c| plane.* = input[c * stride + round * w ..][0..n];
        equalize(planes, w, h, luma, output);
        for (output) |v| checksum += v;
    }

    var buf: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    try out.print("{d}\n{d}\n", .{ w, checksum });
    try out.flush();
}
