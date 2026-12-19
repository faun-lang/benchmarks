// Fannkuch-redux: count the flips of every permutation's front until 0 comes first.
const std = @import("std");

fn flips(perm: []usize, order: []const usize) i64 {
    @memcpy(perm, order);
    var count: i64 = 0;
    while (perm[0] != 0) : (count += 1) {
        std.mem.reverse(usize, perm[0 .. perm[0] + 1]);
    }
    return count;
}

// Turn the first i + 1 elements left by one, for the shortest prefix that
// has not yet been turned i + 1 times. Returns false after the last permutation.
fn nextPermutation(order: []usize, turns: []usize) bool {
    for (1..order.len) |i| {
        std.mem.rotate(usize, order[0 .. i + 1], 1);
        turns[i] += 1;
        if (turns[i] <= i) return true;
        turns[i] = 0;
    }
    return false;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "7", 10);

    const order = try gpa.alloc(usize, n);
    defer gpa.free(order);
    const turns = try gpa.alloc(usize, n);
    defer gpa.free(turns);
    const perm = try gpa.alloc(usize, n);
    defer gpa.free(perm);
    for (order, turns, 0..) |*o, *t, i| {
        o.* = i;
        t.* = 0;
    }

    var checksum: i64 = 0;
    var max_flips: i64 = 0;
    var index: usize = 0;
    while (true) : (index += 1) {
        const count = flips(perm, order);
        checksum += if (index % 2 == 0) count else -count;
        max_flips = @max(max_flips, count);
        if (!nextPermutation(order, turns)) break;
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{}\nPfannkuchen({}) = {}\n", .{ checksum, n, max_flips });
    try stdout.interface.flush();
}
