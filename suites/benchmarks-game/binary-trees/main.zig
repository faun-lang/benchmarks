// The Computer Language Benchmarks Game
// https://salsa.debian.org/benchmarksgame-team/benchmarksgame/
//
// Zig after the C program contributed by Kevin Carson.

const std = @import("std");
const Allocator = std.mem.Allocator;

const min_depth = 4;

const Node = struct {
    left: ?*Node = null,
    right: ?*Node = null,

    fn make(gpa: Allocator, depth: usize) Allocator.Error!*Node {
        const node = try gpa.create(Node);
        node.* = .{};
        if (depth > 0) {
            node.left = try make(gpa, depth - 1);
            node.right = try make(gpa, depth - 1);
        }
        return node;
    }

    fn deinit(node: *Node, gpa: Allocator) void {
        if (node.left) |left| left.deinit(gpa);
        if (node.right) |right| right.deinit(gpa);
        gpa.destroy(node);
    }

    fn check(node: *const Node) usize {
        var sum: usize = 1;
        if (node.left) |left| sum += left.check();
        if (node.right) |right| sum += right.check();
        return sum;
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "10", 10);
    const max_depth = @max(min_depth + 2, n);

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;

    {
        const stretch_depth = max_depth + 1;
        const stretch_tree = try Node.make(gpa, stretch_depth);
        defer stretch_tree.deinit(gpa);
        try out.print("stretch tree of depth {d}\t check: {d}\n", .{ stretch_depth, stretch_tree.check() });
    }
    const long_lived_tree = try Node.make(gpa, max_depth);
    defer long_lived_tree.deinit(gpa);

    var depth: usize = min_depth;
    while (depth <= max_depth) : (depth += 2) {
        const iterations = @as(usize, 1) << @intCast(max_depth - depth + min_depth);
        var sum: usize = 0;
        for (0..iterations) |_| {
            const tree = try Node.make(gpa, depth);
            defer tree.deinit(gpa);
            sum += tree.check();
        }
        try out.print("{d}\t trees of depth {d}\t check: {d}\n", .{ iterations, depth, sum });
    }
    try out.print("long lived tree of depth {d}\t check: {d}\n", .{ max_depth, long_lived_tree.check() });
    try out.flush();
}
