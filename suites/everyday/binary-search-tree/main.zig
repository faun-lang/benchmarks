// Binary search tree: insert numbers into a tree, and print its size and height.

const std = @import("std");
const Allocator = std.mem.Allocator;

fn Tree(comptime T: type) type {
    return struct {
        const Self = @This();
        const Node = struct {
            left: Self = .{},
            item: T,
            right: Self = .{},
        };

        root: ?*Node = null,

        fn deinit(tree: Self, gpa: Allocator) void {
            const node = tree.root orelse return;
            node.left.deinit(gpa);
            node.right.deinit(gpa);
            gpa.destroy(node);
        }

        fn insert(tree: *Self, gpa: Allocator, item: T) !void {
            const node = tree.root orelse {
                const made = try gpa.create(Node);
                made.* = .{ .item = item };
                tree.root = made;
                return;
            };
            switch (std.math.order(item, node.item)) {
                .lt => try node.left.insert(gpa, item),
                .gt => try node.right.insert(gpa, item),
                .eq => {},
            }
        }

        fn size(tree: Self) usize {
            const node = tree.root orelse return 0;
            return node.left.size() + 1 + node.right.size();
        }

        fn height(tree: Self) usize {
            const node = tree.root orelse return 0;
            return 1 + @max(node.left.height(), node.right.height());
        }
    };
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var tree: Tree(u64) = .{};
    defer tree.deinit(gpa);
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    while (try stdin.interface.takeDelimiter('\n')) |line| {
        try tree.insert(gpa, try std.fmt.parseInt(u64, line, 10));
    }
    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("size {d}\nheight {d}\n", .{ tree.size(), tree.height() });
    try stdout.interface.flush();
}
