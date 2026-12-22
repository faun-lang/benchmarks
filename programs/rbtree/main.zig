// Rbtree: insert keys into a left-leaning red-black tree, then count the true values.
const std = @import("std");

const Node = struct {
    key: u32,
    value: bool,
    red: bool = true,
    left: ?*Node = null,
    right: ?*Node = null,
};

fn isRed(node: ?*Node) bool {
    return if (node) |n| n.red else false;
}

fn rotateLeft(node: *Node) *Node {
    const right = node.right.?;
    node.right = right.left;
    right.left = node;
    right.red = node.red;
    node.red = true;
    return right;
}

fn rotateRight(node: *Node) *Node {
    const left = node.left.?;
    node.left = left.right;
    left.right = node;
    left.red = node.red;
    node.red = true;
    return left;
}

fn insert(gpa: std.mem.Allocator, tree: ?*Node, key: u32, value: bool) !*Node {
    var node = tree orelse {
        const node = try gpa.create(Node);
        node.* = .{ .key = key, .value = value };
        return node;
    };
    if (key < node.key) {
        node.left = try insert(gpa, node.left, key, value);
    } else if (key > node.key) {
        node.right = try insert(gpa, node.right, key, value);
    } else {
        node.value = value;
    }

    if (isRed(node.right) and !isRed(node.left)) node = rotateLeft(node);
    if (isRed(node.left) and isRed(node.left.?.left)) node = rotateRight(node);
    if (isRed(node.left) and isRed(node.right)) {
        node.red = true;
        node.left.?.red = false;
        node.right.?.red = false;
    }
    return node;
}

fn count(tree: ?*Node) usize {
    const node = tree orelse return 0;
    return @intFromBool(node.value) + count(node.left) + count(node.right);
}

fn height(tree: ?*Node) usize {
    const node = tree orelse return 0;
    return 1 + @max(height(node.left), height(node.right));
}

fn destroy(gpa: std.mem.Allocator, tree: ?*Node) void {
    const node = tree orelse return;
    destroy(gpa, node.left);
    destroy(gpa, node.right);
    gpa.destroy(node);
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u32, args.next() orelse "1000", 10);

    var tree: ?*Node = null;
    defer destroy(init.gpa, tree);
    var key = n;
    while (key > 0) {
        key -= 1;
        const root = try insert(init.gpa, tree, key, key % 10 == 0);
        root.red = false;
        tree = root;
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {}\n", .{ count(tree), height(tree) });
    try stdout.interface.flush();
}
