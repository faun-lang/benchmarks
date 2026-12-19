// Tree: build a complete binary tree with a number at every node, and sum it eight times.
// This repo's Zig, after Goose's bench/goose/tree.goose (Apache-2.0): each node
// is an allocation of its own, and the tree is freed at the end.

const std = @import("std");
const Allocator = std.mem.Allocator;

/// The xorshift64 state after `x`.
fn next(x: u64) u64 {
    var v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    return v;
}

const passes = 8;

const Node = struct {
    v: i32,
    l: ?*Node = null,
    r: ?*Node = null,

    fn build(gpa: Allocator, depth: u6, seed: u64) !*Node {
        const n = try gpa.create(Node);
        n.* = .{ .v = @intCast(seed % 1000) };
        if (depth > 0) {
            n.l = try build(gpa, depth - 1, next(seed));
            n.r = try build(gpa, depth - 1, next(seed +% 1));
        }
        return n;
    }

    fn deinit(n: *Node, gpa: Allocator) void {
        if (n.l) |l| l.deinit(gpa);
        if (n.r) |r| r.deinit(gpa);
        gpa.destroy(n);
    }

    fn sum(n: *const Node, p: i64) i64 {
        var s = @as(i64, n.v) ^ p;
        if (n.l) |l| s += l.sum(p);
        if (n.r) |r| s += r.sum(p);
        return s;
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const depth = try std.fmt.parseInt(u6, args.next() orelse return error.Usage, 10);

    const root = try Node.build(gpa, depth, 12345);
    defer root.deinit(gpa);
    const count = (@as(i64, 1) << (depth + 1)) - 1;
    var total: i64 = 0;
    for (0..passes) |p| total += root.sum(@intCast(p));

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n", .{ count, total });
    try stdout.interface.flush();
}
