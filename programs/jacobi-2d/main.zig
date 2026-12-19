// Jacobi-2d: average each point of a grid with its four neighbours, into a second grid and back.
const std = @import("std");

fn step(n: usize, from: []const f64, to: []f64) void {
    for (1..n - 1) |i| {
        for (1..n - 1) |j| {
            to[i * n + j] = 0.2 * (from[i * n + j] + from[i * n + j - 1] + from[i * n + j + 1] + from[(i + 1) * n + j] + from[(i - 1) * n + j]);
        }
    }
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);
    const size: f64 = @floatFromInt(n);

    const a = try init.gpa.alloc(f64, n * n);
    defer init.gpa.free(a);
    const b = try init.gpa.alloc(f64, n * n);
    defer init.gpa.free(b);
    for (0..n) |i| {
        for (0..n) |j| {
            a[i * n + j] = @as(f64, @floatFromInt(i * (j + 2) + 2)) / size;
            b[i * n + j] = @as(f64, @floatFromInt(i * (j + 3) + 3)) / size;
        }
    }
    for (0..100) |_| {
        step(n, a, b);
        step(n, b, a);
    }
    var sum: f64 = 0;
    for (a) |x| sum += x;

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d:.6}\n", .{sum / size / size});
    try stdout.interface.flush();
}
