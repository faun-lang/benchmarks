// LU: factor a matrix into lower and upper triangles in place, without
// pivoting, after PolyBench/C 4.2.1's linear-algebra/solvers/lu (OSU), the
// matrix made from the round's number each round.

const std = @import("std");

const rounds = 2;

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
        // Diagonally dominant, so that it factors without pivoting.
        for (0..n) |i| {
            for (0..n) |j| {
                a[i * n + j] = if (i == j) nf else @as(f64, @floatFromInt((i + j + r) % n)) / nf;
            }
        }
        for (0..n) |i| {
            for (0..i) |j| {
                for (0..j) |k| a[i * n + j] -= a[i * n + k] * a[k * n + j];
                a[i * n + j] /= a[j * n + j];
            }
            for (i..n) |j| {
                for (0..i) |k| a[i * n + j] -= a[i * n + k] * a[k * n + j];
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
