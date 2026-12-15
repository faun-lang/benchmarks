// Correlation: the correlation matrix of a data set's columns, after
// PolyBench/C 4.2.1's datamining/correlation (OSU), the data made from the
// round's number each round.

const std = @import("std");

const rounds = 2;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    // As many columns as rows.
    const m = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);
    const n = m;
    const float_n: f64 = @floatFromInt(n);
    const mf: f64 = @floatFromInt(m);
    const eps = 0.1;
    const data = try gpa.alloc(f64, n * m);
    defer gpa.free(data);
    const corr = try gpa.alloc(f64, m * m);
    defer gpa.free(corr);
    const mean = try gpa.alloc(f64, m);
    defer gpa.free(mean);
    const stddev = try gpa.alloc(f64, m);
    defer gpa.free(stddev);
    // Each value, in millionths, cut to a whole number and summed.
    var checksum: i64 = 0;
    for (0..rounds) |r| {
        for (0..n) |i| {
            for (0..m) |j| data[i * m + j] = @as(f64, @floatFromInt((i * j + r) % m)) / mf;
        }
        for (0..m) |j| {
            mean[j] = 0.0;
            for (0..n) |i| mean[j] += data[i * m + j];
            mean[j] /= float_n;
        }
        for (0..m) |j| {
            stddev[j] = 0.0;
            for (0..n) |i| stddev[j] += (data[i * m + j] - mean[j]) * (data[i * m + j] - mean[j]);
            stddev[j] /= float_n;
            stddev[j] = @sqrt(stddev[j]);
            stddev[j] = if (stddev[j] <= eps) 1.0 else stddev[j];
        }
        for (0..n) |i| {
            for (0..m) |j| {
                data[i * m + j] -= mean[j];
                data[i * m + j] /= @sqrt(float_n) * stddev[j];
            }
        }
        for (0..m - 1) |i| {
            corr[i * m + i] = 1.0;
            for (i + 1..m) |j| {
                corr[i * m + j] = 0.0;
                for (0..n) |k| corr[i * m + j] += data[k * m + i] * data[k * m + j];
                corr[j * m + i] = corr[i * m + j];
            }
        }
        corr[(m - 1) * m + m - 1] = 1.0;
        for (corr) |v| checksum += @intFromFloat(v * 1000000.0);
    }

    var buf: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    try out.print("{d}\n{d}\n", .{ m, checksum });
    try out.flush();
}
