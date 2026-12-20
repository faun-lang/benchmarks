// Spectral norm: estimate the largest singular value of an infinite matrix by the power method.
const std = @import("std");

fn entry(i: usize, j: usize) f64 {
    return 1 / @as(f64, @floatFromInt((i + j) * (i + j + 1) / 2 + i + 1));
}

fn times(u: []const f64, out: []f64) void {
    for (out, 0..) |*x, i| {
        x.* = 0;
        for (u, 0..) |y, j| x.* += entry(i, j) * y;
    }
}

fn timesTransposed(u: []const f64, out: []f64) void {
    for (out, 0..) |*x, i| {
        x.* = 0;
        for (u, 0..) |y, j| x.* += entry(j, i) * y;
    }
}

fn timesBoth(gpa: std.mem.Allocator, u: []const f64, out: []f64) !void {
    const v = try gpa.alloc(f64, u.len);
    defer gpa.free(v);
    times(u, v);
    timesTransposed(v, out);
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
    @memset(u, 1);
    for (0..10) |_| {
        try timesBoth(gpa, u, v);
        try timesBoth(gpa, v, u);
    }
    var uv: f64 = 0;
    var vv: f64 = 0;
    for (u, v) |a, b| {
        uv += a * b;
        vv += b * b;
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d:.9}\n", .{@sqrt(uv / vv)});
    try stdout.interface.flush();
}
