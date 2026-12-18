// Invert tree: build a perfect binary tree, invert a copy of it twice, and
// check that it is the original again.

const std = @import("std");
const Allocator = std.mem.Allocator;

// A null root is a leaf.
const Tree = struct {
    const Node = struct { left: Tree, n: u64, right: Tree };

    root: ?*Node = null,

    fn node(gpa: Allocator, left: Tree, n: u64, right: Tree) !Tree {
        const made = try gpa.create(Node);
        made.* = .{ .left = left, .n = n, .right = right };
        return .{ .root = made };
    }

    // Its nodes numbered from n as a heap numbers them, so no two subtrees are equal.
    fn init(gpa: Allocator, depth: u32, n: u64) !Tree {
        if (depth == 0) return .{};
        return node(gpa, try init(gpa, depth - 1, 2 * n), n, try init(gpa, depth - 1, 2 * n + 1));
    }

    fn deinit(tree: Tree, gpa: Allocator) void {
        const here = tree.root orelse return;
        here.left.deinit(gpa);
        here.right.deinit(gpa);
        gpa.destroy(here);
    }

    fn copy(tree: Tree, gpa: Allocator) !Tree {
        const here = tree.root orelse return .{};
        return node(gpa, try here.left.copy(gpa), here.n, try here.right.copy(gpa));
    }

    fn invert(tree: Tree) void {
        const here = tree.root orelse return;
        std.mem.swap(Tree, &here.left, &here.right);
        here.left.invert();
        here.right.invert();
    }

    fn eql(a: Tree, b: Tree) bool {
        const x = a.root orelse return b.root == null;
        const y = b.root orelse return false;
        return x.n == y.n and x.left.eql(y.left) and x.right.eql(y.right);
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
    const tree = try Tree.init(gpa, depth, 1);
    defer tree.deinit(gpa);
    const back = try tree.copy(gpa);
    defer back.deinit(gpa);
    back.invert();
    back.invert();

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const same = if (tree.eql(back)) "True" else "False";
    try stdout.interface.print("Depth {d}: {d} nodes, inverted twice is the same: {s}\n", .{ depth, tree.len(), same });
    try stdout.interface.flush();
}
