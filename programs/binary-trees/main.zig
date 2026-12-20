// Binary trees: build perfect binary trees and count their nodes, each node allocated on its own.
const std = @import("std");
const Allocator = std.mem.Allocator;

const Node = struct {
    left: ?*Node = null,
    right: ?*Node = null,

    fn tree(gpa: Allocator, depth: usize) !*Node {
        const node = try gpa.create(Node);
        node.* = .{};
        if (depth > 0) {
            node.left = try tree(gpa, depth - 1);
            node.right = try tree(gpa, depth - 1);
        }
        return node;
    }

    fn count(node: *const Node) usize {
        const left = node.left orelse return 1;
        return 1 + left.count() + node.right.?.count();
    }

    fn delete(node: *Node, gpa: Allocator) void {
        if (node.left) |left| left.delete(gpa);
        if (node.right) |right| right.delete(gpa);
        gpa.destroy(node);
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const min_depth = 4;
    const n = try std.fmt.parseInt(usize, args.next() orelse "10", 10);
    const max_depth = @max(n, min_depth + 2);

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;

    const stretch = try Node.tree(gpa, max_depth + 1);
    try out.print("stretch tree of depth {}\t check: {}\n", .{ max_depth + 1, stretch.count() });
    stretch.delete(gpa);

    const long_lived = try Node.tree(gpa, max_depth);
    defer long_lived.delete(gpa);
    var depth: usize = min_depth;
    while (depth <= max_depth) : (depth += 2) {
        const trees = @as(usize, 1) << @intCast(max_depth - depth + min_depth);
        var nodes: usize = 0;
        for (0..trees) |_| {
            const node = try Node.tree(gpa, depth);
            nodes += node.count();
            node.delete(gpa);
        }
        try out.print("{}\t trees of depth {}\t check: {}\n", .{ trees, depth, nodes });
    }
    try out.print("long lived tree of depth {}\t check: {}\n", .{ max_depth, long_lived.count() });
    try out.flush();
}
