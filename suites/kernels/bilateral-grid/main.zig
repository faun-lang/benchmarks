// Bilateral grid: smooth a gray image but not across its edges, by gathering
// it into a coarse grid of places and brightnesses, blurring the grid and
// reading each pixel back out of it, after Halide's apps/bilateral_grid
// (MIT), over a window of a taller image that moves down a row each round.
//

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
// Pixels across a cell of the grid.
const s_sigma = 8;
// Cells along the grid's brightness: those a pixel is read from.
const depth = 12;

fn lerp(a: f32, b: f32, t: f32) f32 {
    return a * (1 - t) + b * t;
}

// A grid is `gw` by `gh` by `depth` cells, with two more past each edge for
// the blur, each a sum of brightnesses and a count.
const Grid = struct {
    gw: i64,
    gh: i64,
    cells: [][2]f32,

    fn init(gpa: std.mem.Allocator, gw: i64, gh: i64) !Grid {
        const cells = try gpa.alloc([2]f32, @intCast((gw + 4) * (gh + 4) * (depth + 4)));
        @memset(cells, .{ 0, 0 });
        return .{ .gw = gw, .gh = gh, .cells = cells };
    }

    fn at(g: Grid, x: i64, y: i64, z: i64) usize {
        return @intCast(((z + 2) * (g.gh + 4) + y + 2) * (g.gw + 4) + x + 2);
    }

    fn get(g: Grid, x: i64, y: i64, z: i64, c: usize) f32 {
        return g.cells[g.at(x, y, z)][c];
    }
};

// `src` blurred by 1 4 6 4 1 into `dst`, between cells `step` apart, at
// every cell from `from` up to `to`.
fn blur(src: Grid, dst: Grid, step: usize, from: [3]i64, to: [3]i64) void {
    var z = from[2];
    while (z < to[2]) : (z += 1) {
        var y = from[1];
        while (y < to[1]) : (y += 1) {
            var x = from[0];
            while (x < to[0]) : (x += 1) {
                const i = src.at(x, y, z);
                for (0..2) |c| {
                    dst.cells[i][c] = src.cells[i - 2 * step][c] + src.cells[i - step][c] * 4 +
                        src.cells[i][c] * 6 + src.cells[i + step][c] * 4 + src.cells[i + 2 * step][c];
                }
            }
        }
    }
}

// `in`, `w` by `h`, smoothed into `out`, using the grids for scratch.
fn bilateral(in: []const f32, w: i64, h: i64, r_sigma: f32, grids: [4]Grid, out: []f32) void {
    const hist, const bz, const bx, const by = grids;
    const gw = hist.gw;
    const gh = hist.gh;
    @memset(hist.cells, .{ 0, 0 });
    // Each cell gathers the `s_sigma` by `s_sigma` pixels around it, those
    // past an edge taking the edge's.
    var y: i64 = -2;
    while (y < gh + 2) : (y += 1) {
        var x: i64 = -2;
        while (x < gw + 2) : (x += 1) {
            for (0..s_sigma) |ry| {
                for (0..s_sigma) |rx| {
                    const px = std.math.clamp(x * s_sigma + @as(i64, @intCast(rx)) - s_sigma / 2, 0, w - 1);
                    const py = std.math.clamp(y * s_sigma + @as(i64, @intCast(ry)) - s_sigma / 2, 0, h - 1);
                    const val = std.math.clamp(in[@intCast(py * w + px)], 0, 1);
                    const zi: i64 = @intFromFloat(val * (1 / r_sigma) + 0.5);
                    const i = hist.at(x, y, zi);
                    hist.cells[i][0] += val;
                    hist.cells[i][1] += 1;
                }
            }
        }
    }
    const step_y: usize = @intCast(gw + 4);
    const step_z = step_y * @as(usize, @intCast(gh + 4));
    blur(hist, bz, step_z, .{ -2, -2, 0 }, .{ gw + 2, gh + 2, depth });
    blur(bz, bx, 1, .{ 0, -2, 0 }, .{ gw, gh + 2, depth });
    blur(bx, by, step_y, .{ 0, 0, 0 }, .{ gw, gh, depth });
    // Each pixel is the blurred grid between the eight cells around it.
    y = 0;
    while (y < h) : (y += 1) {
        var x: i64 = 0;
        while (x < w) : (x += 1) {
            const val = std.math.clamp(in[@intCast(y * w + x)], 0, 1);
            const zv = val * (1 / r_sigma);
            const zi: i64 = @intFromFloat(zv);
            const zf = zv - @as(f32, @floatFromInt(zi));
            const xf = @as(f32, @floatFromInt(@mod(x, s_sigma))) / s_sigma;
            const yf = @as(f32, @floatFromInt(@mod(y, s_sigma))) / s_sigma;
            const xi = @divTrunc(x, s_sigma);
            const yi = @divTrunc(y, s_sigma);
            var result: [2]f32 = undefined;
            for (&result, 0..) |*r, c| {
                r.* = lerp(
                    lerp(
                        lerp(by.get(xi, yi, zi, c), by.get(xi + 1, yi, zi, c), xf),
                        lerp(by.get(xi, yi + 1, zi, c), by.get(xi + 1, yi + 1, zi, c), xf),
                        yf,
                    ),
                    lerp(
                        lerp(by.get(xi, yi, zi + 1, c), by.get(xi + 1, yi, zi + 1, c), xf),
                        lerp(by.get(xi, yi + 1, zi + 1, c), by.get(xi + 1, yi + 1, zi + 1, c), xf),
                        yf,
                    ),
                    zf,
                );
            }
            out[@intCast(y * w + x)] = result[0] / result[1];
        }
    }
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const w = try std.fmt.parseInt(i64, args.next() orelse return error.Usage, 10);
    const h = w;
    // The image is `rounds` rows taller than a round's window.
    const input = try gpa.alloc(f32, @intCast(w * (h + rounds)));
    defer gpa.free(input);
    var stream = Stream.init(12345);
    for (input) |*v| v.* = @as(f32, @floatFromInt(stream.below(65535) + 1)) / 65535.0;
    // Cells reach one past the last pixel's, for reading between them.
    const gw = @divTrunc(w - 1, s_sigma) + 2;
    const gh = @divTrunc(h - 1, s_sigma) + 2;
    var grids: [4]Grid = undefined;
    for (&grids) |*g| g.* = try Grid.init(gpa, gw, gh);
    defer for (grids) |g| gpa.free(g.cells);
    const n: usize = @intCast(w * h);
    const output = try gpa.alloc(f32, n);
    defer gpa.free(output);
    // Each output value, in millionths, cut to a whole number and summed.
    var checksum: i64 = 0;
    for (0..rounds) |round| {
        const window = input[round * @as(usize, @intCast(w)) ..][0..n];
        bilateral(window, w, h, 0.1, grids, output);
        for (output) |v| checksum += @intFromFloat(v * 1000000.0);
    }

    var buf: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    try out.print("{d}\n{d}\n", .{ w, checksum });
    try out.flush();
}
