// Permute: walk every permutation of seven numbers by swapping in place, as many times as asked.
// This repo's Zig, after Are We Fast Yet's benchmarks/C++/src/permute.h (MIT),
// changed to take its number of iterations as an argument.

const std = @import("std");

const Permute = struct {
    count: i32 = 0,
    checksum: i32 = 0,
    v: []i32 = &.{},

    fn swap(p: *Permute, i: usize, j: usize) void {
        std.mem.swap(i32, &p.v[i], &p.v[j]);
    }

    fn permute(p: *Permute, n: usize) void {
        p.count += 1;
        if (n != 1) {
            p.permute(n - 1);
            var i = n - 1;
            while (i > 0) {
                i -= 1;
                p.swap(n - 1, i);
                p.permute(n - 1);
                p.swap(n - 1, i);
            }
        } else {
            p.checksum = (p.checksum * 31 + p.v[0]) & 65535;
        }
    }

    fn benchmark(p: *Permute, gpa: std.mem.Allocator) !i32 {
        p.count = 0;
        p.checksum = 0;
        p.v = try gpa.alloc(i32, 7);
        defer gpa.free(p.v);
        for (p.v, 0..) |*x, i| x.* = @intCast(i);
        p.permute(7);
        return p.checksum;
    }
};

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const iterations = try std.fmt.parseInt(i64, args.next() orelse return error.Usage, 10);

    var buf: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    var p: Permute = .{};
    var total: i64 = 0;
    for (0..@intCast(iterations)) |_| {
        const result = try p.benchmark(init.gpa);
        if (result != 720 or p.count != 8660) {
            try out.writeAll("Benchmark failed with incorrect result\n");
            try out.flush();
            std.process.exit(1);
        }
        total += result;
    }
    try out.print("ok\n{d}\n", .{total});
    try out.flush();
}
