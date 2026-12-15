// Qsort: sort a linked list of random numbers a hundred times by quicksort.
// Zig after this repo's C translation of Koka's test/fip/src/qsort/qsort-std.kk
// (Apache-2.0): its size as an argument, the list sorted a fixed hundred times,
// and unsigned 32-bit numbers.

const std = @import("std");
const Allocator = std.mem.Allocator;

const Node = struct {
    value: u32,
    next: ?*Node = null,
};

fn randList(gpa: Allocator, n: usize, start: u32) !?*Node {
    var seed = start;
    var head: ?*Node = null;
    var tail = &head;
    for (0..n) |_| {
        seed = 22695477 *% seed +% 1;
        const node = try gpa.create(Node);
        node.* = .{ .value = seed };
        tail.* = node;
        tail = &node.next;
    }
    return head;
}

fn copy(gpa: Allocator, list: ?*const Node) !?*Node {
    var head: ?*Node = null;
    var tail = &head;
    var at = list;
    while (at) |from| : (at = from.next) {
        const node = try gpa.create(Node);
        node.* = .{ .value = from.value };
        tail.* = node;
        tail = &node.next;
    }
    return head;
}

// Sorts the list and puts it in front of `sorted`, all of whose numbers are
// at least as large as its own.
fn quicksort(xs: ?*Node, sorted: ?*Node) ?*Node {
    const pivot = xs orelse return sorted;
    var lo: ?*Node = null;
    var lo_tail = &lo;
    var hi: ?*Node = null;
    var hi_tail = &hi;
    var at = pivot.next;
    while (at) |y| : (at = y.next) {
        if (y.value < pivot.value) {
            lo_tail.* = y;
            lo_tail = &y.next;
        } else {
            hi_tail.* = y;
            hi_tail = &y.next;
        }
    }
    lo_tail.* = null;
    hi_tail.* = null;
    pivot.next = quicksort(hi, sorted);
    return quicksort(lo, pivot);
}

fn last(list: ?*const Node, fallback: u32) u32 {
    var value = fallback;
    var at = list;
    while (at) |node| : (at = node.next) value = node.value;
    return value;
}

fn destroy(gpa: Allocator, list: ?*Node) void {
    var at = list;
    while (at) |node| {
        at = node.next;
        gpa.destroy(node);
    }
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);

    const xs = try randList(gpa, n, 13);
    defer destroy(gpa, xs);
    var total: u32 = 0;
    for (0..100) |_| {
        const ys = quicksort(try copy(gpa, xs), null);
        total +%= last(ys, 0);
        destroy(gpa, ys);
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("total: {d}\n", .{total});
    try stdout.interface.flush();
}
