// Matmul: multiply two n-by-n matrices of doubles by the plain triple loop.
const std = @import("std");

fn generate(allocator: std.mem.Allocator, n: usize) ![]f64 {
    const a = try allocator.alloc(f64, n * n);
    const size: f64 = @floatFromInt(n);
    const scale = 1 / size / size;
    for (0..n) |i| {
        for (0..n) |j| {
            const fi: f64 = @floatFromInt(i);
            const fj: f64 = @floatFromInt(j);
            a[i * n + j] = scale * (fi - fj) * (fi + fj);
        }
    }
    return a;
}

fn multiply(allocator: std.mem.Allocator, n: usize, a: []const f64, b: []const f64) ![]f64 {
    const c = try allocator.alloc(f64, n * n);
    @memset(c, 0);
    for (0..n) |i| {
        for (0..n) |k| {
            for (0..n) |j| {
                c[i * n + j] += a[i * n + k] * b[k * n + j];
            }
        }
    }
    return c;
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    const a = try generate(init.gpa, n);
    defer init.gpa.free(a);
    const b = try generate(init.gpa, n);
    defer init.gpa.free(b);
    const c = try multiply(init.gpa, n, a, b);
    defer init.gpa.free(c);

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d:.6}\n", .{c[n / 2 * n + n / 2]});
    try stdout.interface.flush();
}
