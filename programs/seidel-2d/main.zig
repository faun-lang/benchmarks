// Seidel-2d: a nine-point stencil averaged in place, each point from its
// neighbours already updated above and to the left, for a number of time
// steps, after PolyBench/C 4.2.1's stencils/seidel-2d (OSU), its input made
// from the round's number each round.

const std = @import("std");

const rounds = 4;
const tsteps = 20;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);
    const nf: f64 = @floatFromInt(n);
    const a = try gpa.alloc(f64, n * n);
    defer gpa.free(a);
    // Each value, in millionths, cut to a whole number and summed.
    var checksum: i64 = 0;
    for (0..rounds) |r| {
        for (0..n) |i| {
            for (0..n) |j| a[i * n + j] = @as(f64, @floatFromInt(i * (j + 2) + 2 + r)) / nf;
        }
        for (0..tsteps) |_| {
            for (1..n - 1) |i| {
                for (1..n - 1) |j| {
                    a[i * n + j] = (a[(i - 1) * n + j - 1] + a[(i - 1) * n + j] + a[(i - 1) * n + j + 1] +
                        a[i * n + j - 1] + a[i * n + j] + a[i * n + j + 1] +
                        a[(i + 1) * n + j - 1] + a[(i + 1) * n + j] + a[(i + 1) * n + j + 1]) / 9.0;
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
