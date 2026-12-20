// Merge sort: sort a linked list of random numbers by merging sorted halves.
const std = @import("std");

const Node = struct {
    value: u32,
    next: ?*Node,
};

fn merge(left_list: ?*Node, right_list: ?*Node) ?*Node {
    var left = left_list;
    var right = right_list;
    var head: ?*Node = null;
    var tail = &head;
    while (left != null and right != null) {
        if (left.?.value <= right.?.value) {
            tail.* = left;
            left = left.?.next;
        } else {
            tail.* = right;
            right = right.?.next;
        }
        tail = &tail.*.?.next;
    }
    tail.* = left orelse right;
    return head;
}

fn sort(list: ?*Node, length: usize) ?*Node {
    if (length < 2) return list;
    var last = list.?;
    for (1..length / 2) |_| last = last.next.?;
    const right = last.next;
    last.next = null;
    return merge(sort(list, length / 2), sort(right, length - length / 2));
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const length = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    var list: ?*Node = null;
    var random: u32 = 1;
    for (0..length) |_| {
        random = random *% 22695477 +% 1;
        const node = try init.gpa.create(Node);
        node.* = .{ .value = random, .next = list };
        list = node;
    }
    list = sort(list, length);
    const smallest = list.?.value;
    var middle: u32 = 0;
    var largest: u32 = 0;
    var i: usize = 0;
    while (list) |node| : (i += 1) {
        if (i == length / 2) middle = node.value;
        largest = node.value;
        list = node.next;
        init.gpa.destroy(node);
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {} {}\n", .{ smallest, middle, largest });
    try stdout.interface.flush();
}
