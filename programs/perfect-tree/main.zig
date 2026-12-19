// Perfect tree: build a perfect binary tree, and count its nodes.

const std = @import("std");
const Allocator = std.mem.Allocator;

// A null root is a leaf.
const Tree = struct {
    const Node = struct { left: Tree, right: Tree };

    root: ?*Node = null,

    fn init(gpa: Allocator, depth: u32) !Tree {
        if (depth == 0) return .{};
        const made = try gpa.create(Node);
        made.* = .{ .left = try init(gpa, depth - 1), .right = try init(gpa, depth - 1) };
        return .{ .root = made };
    }

    fn deinit(tree: Tree, gpa: Allocator) void {
        const here = tree.root orelse return;
        here.left.deinit(gpa);
        here.right.deinit(gpa);
        gpa.destroy(here);
    }

    // Every node, the leaves among them.
    fn len(tree: Tree) u64 {
        const here = tree.root orelse return 1;
        return 1 + here.left.len() + here.right.len();
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const depth = if (args.next()) |arg| try std.fmt.parseInt(u32, arg, 10) else 10;
    const tree = try Tree.init(gpa, depth);
    defer tree.deinit(gpa);

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("Depth {d}: {d} nodes\n", .{ depth, tree.len() });
    try stdout.interface.flush();
}
