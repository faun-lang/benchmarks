// Jacobi-2d: a five-point stencil averaged from one grid into another and
// back, for a number of time steps, after PolyBench/C 4.2.1's
// stencils/jacobi-2d (OSU), its input made from the round's number each round.

const std = @import("std");

const rounds = 4;
const tsteps = 100;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);
    const nf: f64 = @floatFromInt(n);
    const a = try gpa.alloc(f64, n * n);
    defer gpa.free(a);
    const b = try gpa.alloc(f64, n * n);
    defer gpa.free(b);
    // Each value, in millionths, cut to a whole number and summed.
    var checksum: i64 = 0;
    for (0..rounds) |r| {
        for (0..n) |i| {
            for (0..n) |j| {
                a[i * n + j] = @as(f64, @floatFromInt(i * (j + 2) + 2 + r)) / nf;
                b[i * n + j] = @as(f64, @floatFromInt(i * (j + 3) + 3 + r)) / nf;
            }
        }
        for (0..tsteps) |_| {
            for (1..n - 1) |i| {
                for (1..n - 1) |j| {
                    b[i * n + j] = 0.2 * (a[i * n + j] + a[i * n + j - 1] + a[i * n + 1 + j] + a[(1 + i) * n + j] + a[(i - 1) * n + j]);
                }
            }
            for (1..n - 1) |i| {
                for (1..n - 1) |j| {
                    a[i * n + j] = 0.2 * (b[i * n + j] + b[i * n + j - 1] + b[i * n + 1 + j] + b[(1 + i) * n + j] + b[(i - 1) * n + j]);
                }
            }
        }
        for (a) |v| checksum += @intFromFloat(v * 1000000.0);
    }

    var buf: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    try out.print("{d}\n{d}\n", .{ n, checksum });
    try out.flush();
}
