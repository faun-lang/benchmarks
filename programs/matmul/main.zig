// Matmul: multiply two n-by-n matrices of doubles by the plain triple loop, and print the middle element of the product.
// plb2's src/zig/matmul.zig (CC0), changed to take its size, n, as its
// argument, to print to standard output with six decimals, and to build with
// Zig 0.16: its `main` takes the process's arguments, a variable never
// changed is a constant, and it is laid out by zig fmt.

const std = @import("std");

fn mat_alloc(n: u32) [][]f64 {
    const a = std.heap.page_allocator.alloc([]f64, n) catch unreachable;
    const storage: []f64 = std.heap.page_allocator.alloc(f64, n * n) catch unreachable;
    for (a, 0..) |*row, i| {
        row.* = storage[i * n ..][0..n];
    }
    return a;
}

fn matgen(n: u32) [][]f64 {
    const a = mat_alloc(n);
    const f: f64 = @floatFromInt(n);
    const tmp = 1.0 / f / f;
    for (0..n) |i| {
        const ii: i64 = @bitCast(i);
        for (0..n) |j| {
            const jj: i64 = @bitCast(j);
            a[i][j] = tmp * @as(f64, @floatFromInt(ii - jj)) * @as(f64, @floatFromInt(ii + jj));
        }
    }
    return a;
}

fn matmul(n: u32, a: [][]f64, b: [][]f64) [][]f64 {
    var c = mat_alloc(n);
    for (0..n) |i| {
        for (0..n) |j| {
            c[i][j] = 0.0;
        }
    }
    for (0..n) |i| {
        var ci = c[i];
        for (0..n) |k| {
            const aik = a[i][k];
            const bk = b[k];
            for (0..n) |j| {
                ci[j] += aik * bk[j];
            }
        }
    }
    return c;
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u32, args.next() orelse "1500", 10);
    const a = matgen(n);
    const b = matgen(n);
    const c = matmul(n, a, b);
    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d:.6}\n", .{c[n >> 1][n >> 1]});
    try stdout.interface.flush();
    // FIXME: deallocate!
}
