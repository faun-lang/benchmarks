// The Computer Language Benchmarks Game
// https://salsa.debian.org/benchmarksgame-team/benchmarksgame/
//
// Zig after the C program converted by Joseph Piché
// from the Java version by Oleg Mazurov and Isaac Gouy.

const std = @import("std");

const Result = struct { checksum: i64, max_flips: usize };

fn fannkuchRedux(perm: []usize, perm1: []usize, count: []usize) Result {
    const n = perm.len;
    var max_flips: usize = 0;
    var perm_count: usize = 0;
    var checksum: i64 = 0;

    for (perm1, 0..) |*p, i| p.* = i;
    var r = n;

    while (true) {
        while (r != 1) : (r -= 1) count[r - 1] = r;

        @memcpy(perm, perm1);
        var flips: usize = 0;
        while (perm[0] != 0) : (flips += 1) {
            const k = perm[0];
            std.mem.reverse(usize, perm[0 .. k + 1]);
        }

        max_flips = @max(max_flips, flips);
        if (perm_count % 2 == 0) checksum += @intCast(flips) else checksum -= @intCast(flips);

        // Use incremental change to generate another permutation.
        while (true) : (r += 1) {
            if (r == n) return .{ .checksum = checksum, .max_flips = max_flips };
            const perm0 = perm1[0];
            for (0..r) |i| perm1[i] = perm1[i + 1];
            perm1[r] = perm0;
            count[r] -= 1;
            if (count[r] > 0) break;
        }
        perm_count += 1;
    }
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "7", 10);

    const perm = try gpa.alloc(usize, n);
    defer gpa.free(perm);
    const perm1 = try gpa.alloc(usize, n);
    defer gpa.free(perm1);
    const count = try gpa.alloc(usize, n);
    defer gpa.free(count);
    const result = fannkuchRedux(perm, perm1, count);

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("{d}\nPfannkuchen({d}) = {d}\n", .{ result.checksum, n, result.max_flips });
    try out.flush();
}
