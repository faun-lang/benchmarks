// Rbtree: insert n keys into a red-black tree, then count the values that are true.
// Zig after Koka's test/fip/src/rbtree/rbtree-clrs.c (Apache-2.0), the tree of
// _Introduction to Algorithms_ changed in place, adapted to the driver of Koka's
// test/bench/koka/rbtree.kk: one tree of n keys, its size as an argument.

const std = @import("std");
const Allocator = std.mem.Allocator;

const Color = enum { red, black };

const Node = struct {
    key: i32 = 0,
    value: bool = false,
    color: Color,
    left: *Node = undefined,
    right: *Node = undefined,
    parent: *Node = undefined,
};

const Tree = struct {
    nil: *Node,
    root: *Node,

    fn init(gpa: Allocator) !Tree {
        const sentinel = try gpa.create(Node);
        sentinel.* = .{ .color = .black };
        return .{ .nil = sentinel, .root = sentinel };
    }

    fn deinit(t: *Tree, gpa: Allocator) void {
        t.free(gpa, t.root);
        gpa.destroy(t.nil);
    }

    fn free(t: *Tree, gpa: Allocator, n: *Node) void {
        if (n == t.nil) return;
        t.free(gpa, n.left);
        t.free(gpa, n.right);
        gpa.destroy(n);
    }

    fn leftRotate(t: *Tree, x: *Node) void {
        const y = x.right;
        x.right = y.left;
        if (y.left != t.nil) y.left.parent = x;
        y.parent = x.parent;
        if (x.parent == t.nil) {
            t.root = y;
        } else if (x == x.parent.left) {
            x.parent.left = y;
        } else {
            x.parent.right = y;
        }
        y.left = x;
        x.parent = y;
    }

    fn rightRotate(t: *Tree, x: *Node) void {
        const y = x.left;
        x.left = y.right;
        if (y.right != t.nil) y.right.parent = x;
        y.parent = x.parent;
        if (x.parent == t.nil) {
            t.root = y;
        } else if (x == x.parent.right) {
            x.parent.right = y;
        } else {
            x.parent.left = y;
        }
        y.right = x;
        x.parent = y;
    }

    fn insertFixup(t: *Tree, start: *Node) void {
        var z = start;
        while (z.parent.color == .red) {
            if (z.parent == z.parent.parent.left) {
                const y = z.parent.parent.right;
                if (y.color == .red) {
                    z.parent.color = .black;
                    y.color = .black;
                    z.parent.parent.color = .red;
                    z = z.parent.parent;
                } else {
                    if (z == z.parent.right) {
                        z = z.parent;
                        t.leftRotate(z);
                    }
                    z.parent.color = .black;
                    z.parent.parent.color = .red;
                    t.rightRotate(z.parent.parent);
                }
            } else {
                const y = z.parent.parent.left;
                if (y.color == .red) {
                    z.parent.color = .black;
                    y.color = .black;
                    z.parent.parent.color = .red;
                    z = z.parent.parent;
                } else {
                    if (z == z.parent.left) {
                        z = z.parent;
                        t.rightRotate(z);
                    }
                    z.parent.color = .black;
                    z.parent.parent.color = .red;
                    t.leftRotate(z.parent.parent);
                }
            }
        }
        t.root.color = .black;
    }

    fn insert(t: *Tree, gpa: Allocator, key: i32, value: bool) !void {
        const z = try gpa.create(Node);
        z.* = .{ .key = key, .value = value, .color = .red, .left = t.nil, .right = t.nil };
        var y = t.nil;
        var x = t.root;
        while (x != t.nil) {
            y = x;
            x = if (z.key < x.key) x.left else x.right;
        }
        z.parent = y;
        if (y == t.nil) {
            t.root = z;
        } else if (z.key < y.key) {
            y.left = z;
        } else {
            y.right = z;
        }
        t.insertFixup(z);
    }

    fn countTrue(t: *const Tree, n: *const Node) i32 {
        if (n == t.nil) return 0;
        return t.countTrue(n.left) + t.countTrue(n.right) + @intFromBool(n.value);
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(i32, args.next() orelse return error.Usage, 10);

    var t = try Tree.init(gpa);
    defer t.deinit(gpa);
    var i = n - 1;
    while (i >= 0) : (i -= 1) try t.insert(gpa, i, @rem(i, 10) == 0);

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n", .{t.countTrue(t.root)});
    try stdout.interface.flush();
}
