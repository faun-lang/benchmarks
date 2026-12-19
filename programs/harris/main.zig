// Harris: the Harris corner response of a colour image, after Halide's
// apps/harris (MIT), over a window of a taller image that moves down a row
// each round.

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

// The sum of the nine values of `f`, `w` wide, around (x, y).
fn sum3x3(f: []const f32, w: usize, x: usize, y: usize) f32 {
    const above = f[(y - 1) * w ..];
    const row = f[y * w ..];
    const below = f[(y + 1) * w ..];
    return above[x - 1] + row[x - 1] + below[x - 1] + above[x] + row[x] + below[x] +
        above[x + 1] + row[x + 1] + below[x + 1];
}

const Scratch = struct { gray: []f32, ixx: []f32, iyy: []f32, ixy: []f32 };

// The response at each pixel three in from the edge of the colour planes,
// each `w` by `h`, into `out`.
fn harris(planes: [3][]const f32, w: usize, h: usize, s: Scratch, out: []f32) void {
    const red, const green, const blue = planes;
    for (s.gray, red, green, blue) |*g, r, gr, b| g.* = 0.299 * r + 0.587 * gr + 0.114 * b;
    for (1..h - 1) |y| {
        const above = s.gray[(y - 1) * w ..];
        const row = s.gray[y * w ..];
        const below = s.gray[(y + 1) * w ..];
        for (1..w - 1) |x| {
            const iy = above[x - 1] * (-1.0 / 12.0) + below[x - 1] * (1.0 / 12.0) +
                above[x] * (-2.0 / 12.0) + below[x] * (2.0 / 12.0) +
                above[x + 1] * (-1.0 / 12.0) + below[x + 1] * (1.0 / 12.0);
            const ix = above[x - 1] * (-1.0 / 12.0) + above[x + 1] * (1.0 / 12.0) +
                row[x - 1] * (-2.0 / 12.0) + row[x + 1] * (2.0 / 12.0) +
                below[x - 1] * (-1.0 / 12.0) + below[x + 1] * (1.0 / 12.0);
            const i = y * w + x;
            s.ixx[i] = ix * ix;
            s.iyy[i] = iy * iy;
            s.ixy[i] = ix * iy;
        }
    }
    for (3..h - 3) |y| {
        for (3..w - 3) |x| {
            const sxx = sum3x3(s.ixx, w, x, y);
            const syy = sum3x3(s.iyy, w, x, y);
            const sxy = sum3x3(s.ixy, w, x, y);
            const det = sxx * syy - sxy * sxy;
            const trace = sxx + syy;
            out[y * w + x] = det - 0.04 * trace * trace;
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
    const s: Scratch = .{
        .gray = try gpa.alloc(f32, n),
        .ixx = try gpa.alloc(f32, n),
        .iyy = try gpa.alloc(f32, n),
        .ixy = try gpa.alloc(f32, n),
    };
    defer for ([_][]f32{ s.gray, s.ixx, s.iyy, s.ixy }) |scratch| gpa.free(scratch);
    const output = try gpa.alloc(f32, n);
    defer gpa.free(output);
    // Each response inside the border, in millionths, cut to a whole number
    // and summed.
    var checksum: i64 = 0;
    for (0..rounds) |round| {
        var planes: [3][]const f32 = undefined;
        for (&planes, 0..) |*plane, c| plane.* = input[c * stride + round * w ..][0..n];
        harris(planes, w, h, s, output);
        for (3..h - 3) |y| {
            for (3..w - 3) |x| checksum += @intFromFloat(output[y * w + x] * 1000000.0);
        }
    }

    var buf: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    try out.print("{d}\n{d}\n", .{ w, checksum });
    try out.flush();
}
