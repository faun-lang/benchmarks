// Tmap: copy a balanced tree of the numbers 1 to n with each number increased, a thousand times, and sum each copy.
// Zig after Koka's test/fip/src/tmap/tmap-std.c (Apache-2.0), as this repo's C
// has it: the tree copied a fixed thousand times, summed in unsigned 32-bit
// numbers that wrap, and each copy freed as it is summed.

const std = @import("std");
const Allocator = std.mem.Allocator;

const Node = struct {
    data: u32,
    left: ?*Node = null,
    right: ?*Node = null,
};

fn createNode(gpa: Allocator, data: u32) !*Node {
    const node = try gpa.create(Node);
    node.* = .{ .data = data };
    return node;
}

fn insertRange(gpa: Allocator, start: i32, end: i32) !?*Node {
    if (start > end) return null;
    const mid = start + @divTrunc(end - start, 2);
    const root = try createNode(gpa, @intCast(mid));
    root.left = try insertRange(gpa, start, mid - 1);
    root.right = try insertRange(gpa, mid + 1, end);
    return root;
}

// The sum of the tree's numbers, freeing it on the way.
fn sumTree(gpa: Allocator, tree: ?*Node) u32 {
    const root = tree orelse return 0;
    const n = root.data +% sumTree(gpa, root.left) +% sumTree(gpa, root.right);
    gpa.destroy(root);
    return n;
}

// A copy of `tree` with `f` applied to each number, in `dest`: down each
// right spine in a loop, and each left subtree by recursion.
fn tmap(gpa: Allocator, tree: ?*const Node, f: fn (u32) u32, first: *?*Node) !void {
    var dest = first;
    var at = tree;
    while (at) |root| : (at = root.right) {
        const copy = try createNode(gpa, root.data);
        try tmap(gpa, root.left, f, &copy.left);
        copy.data = f(copy.data);
        dest.* = copy;
        dest = &copy.right;
    }
    dest.* = null;
}

fn increment(x: u32) u32 {
    return x +% 1;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(i32, args.next() orelse return error.Usage, 10);

    const xs = try insertRange(gpa, 1, n);
    var x: u32 = 0;
    for (0..1000) |_| {
        var ys: ?*Node = null;
        try tmap(gpa, xs, increment, &ys);
        x +%= sumTree(gpa, ys);
    }
    _ = sumTree(gpa, xs); // free xs

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("total: {d}\n", .{x});
    try stdout.interface.flush();
}
