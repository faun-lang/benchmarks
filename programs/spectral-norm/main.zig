// The Computer Language Benchmarks Game
// https://salsa.debian.org/benchmarksgame-team/benchmarksgame/
//
// Zig after the C program contributed by Sebastien Loisel.

const std = @import("std");

fn evalA(i: usize, j: usize) f64 {
    return 1.0 / @as(f64, @floatFromInt((i + j) * (i + j + 1) / 2 + i + 1));
}

fn evalATimesU(u: []const f64, au: []f64) void {
    for (au, 0..) |*a, i| {
        a.* = 0;
        for (u, 0..) |x, j| a.* += evalA(i, j) * x;
    }
}

fn evalAtTimesU(u: []const f64, au: []f64) void {
    for (au, 0..) |*a, i| {
        a.* = 0;
        for (u, 0..) |x, j| a.* += evalA(j, i) * x;
    }
}

fn evalAtATimesU(u: []const f64, atau: []f64, v: []f64) void {
    evalATimesU(u, v);
    evalAtTimesU(v, atau);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "100", 10);

    const u = try gpa.alloc(f64, n);
    defer gpa.free(u);
    const v = try gpa.alloc(f64, n);
    defer gpa.free(v);
    const tmp = try gpa.alloc(f64, n);
    defer gpa.free(tmp);

    @memset(u, 1);
    for (0..10) |_| {
        evalAtATimesU(u, v, tmp);
        evalAtATimesU(v, u, tmp);
    }
    var vbv: f64 = 0;
    var vv: f64 = 0;
    for (u, v) |x, y| {
        vbv += x * y;
        vv += y * y;
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("{d:.9}\n", .{@sqrt(vbv / vv)});
    try out.flush();
}
