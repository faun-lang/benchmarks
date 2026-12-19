// Max filter: the brightest value within a circle of radius 26 around each
// pixel of a colour image, after Halide's apps/max_filter (MIT), over a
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

const rounds = 2;
const radius = 26;
// The halvings of the tallest column a pixel looks along: ceil(log2(radius)) + 1.
const slices = 6;
// Rows each slice keeps above the image.
const top = radius + 1;

// A column across the circle: the rows above and below the pixel to read,
// and the slice to read them from, which together span the circle's height
// there.
const Column = struct { dx: i64, first: i64, second: i64, slice: usize };

// The plane `in`, `w` by `h`, filtered into `out`. `levels` holds `slices`
// planes, each `w` wide, from `top` rows above the image to its last row;
// slice t holds the brightest of each 2^t rows going down.
fn maxFilter(in: []const f32, w: usize, h: usize, levels: [slices][]f32, out: []f32) void {
    const last_row: i64 = @intCast(h - 1);
    for (0..top + h) |row| {
        const y = std.math.clamp(@as(i64, @intCast(row)) - top, 0, last_row);
        @memcpy(levels[0][row * w ..][0..w], in[@as(usize, @intCast(y)) * w ..][0..w]);
    }
    for (1..slices) |t| {
        const last = levels[t - 1];
        const slice = levels[t];
        for (0..top + h) |row| {
            // Rows past the last are the last, in every slice.
            const below = @min(row + (@as(usize, 1) << @intCast(t - 1)), top + h - 1);
            for (0..w) |x| slice[row * w + x] = @max(last[row * w + x], last[below * w + x]);
        }
    }
    var columns: [2 * radius + 1]Column = undefined;
    for (&columns, 0..) |*column, i| {
        const dx = @as(i64, @intCast(i)) - radius;
        var height: i64 = 0;
        for (0..radius + 1) |dy| {
            const d: i64 = @intCast(dy);
            if (@as(f32, @floatFromInt(dx * dx + d * d)) < (radius + 0.25) * (radius + 0.25)) height += 1;
        }
        const t = std.math.clamp(height, 0, radius + 1);
        // floor(log2(2t + 1))
        const slice = std.math.clamp(std.math.log2_int(u64, @intCast(2 * t + 1)), 0, slices);
        const second = t + 1 - std.math.clamp(@as(i64, 1) << slice, 0, 2 * radius);
        column.* = .{ .dx = dx, .first = -t, .second = second, .slice = slice };
    }
    for (0..h) |y| {
        for (0..w) |x| {
            var best: f32 = 0;
            for (columns) |c| {
                const at: usize = @intCast(std.math.clamp(@as(i64, @intCast(x)) + c.dx, 0, @as(i64, @intCast(w - 1))));
                const row: i64 = @as(i64, @intCast(y)) + top;
                const a = levels[c.slice][@as(usize, @intCast(row + c.first)) * w + at];
                const b = levels[c.slice][@as(usize, @intCast(row + c.second)) * w + at];
                best = @max(best, @max(a, b));
            }
            out[y * w + x] = best;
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
    var levels: [slices][]f32 = undefined;
    for (&levels) |*level| level.* = try gpa.alloc(f32, (top + h) * w);
    defer for (levels) |level| gpa.free(level);
    const output = try gpa.alloc(f32, n);
    defer gpa.free(output);
    // The sum of every output value, in 65535ths, cut to a whole number.
    var checksum: i64 = 0;
    for (0..rounds) |round| {
        for (0..3) |c| {
            maxFilter(input[c * stride + round * w ..][0..n], w, h, levels, output);
            for (output) |v| checksum += @intFromFloat(v * 65535.0);
        }
    }

    var buf: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    try out.print("{d}\n{d}\n", .{ w, checksum });
    try out.flush();
}
