// Sorted map: insert, look up, visit in ranges and remove keys in a map that keeps them in order.
const std = @import("std");

const Treap = std.Treap(u64, std.math.order);

// The treap links nodes and holds no values, so each entry has its node in it.
const Entry = struct {
    node: Treap.Node = undefined,
    value: u64,

    fn of(node: *Treap.Node) *Entry {
        return @fieldParentPtr("node", node);
    }
};

// The first node whose key is at least `key`.
fn firstFrom(treap: *const Treap, key: u64) ?*Treap.Node {
    var first: ?*Treap.Node = null;
    var at = treap.root;
    while (at) |node| {
        if (node.key < key) {
            at = node.children[1];
        } else {
            first = node;
            at = node.children[0];
        }
    }
    return first;
}

fn destroy(gpa: std.mem.Allocator, tree: ?*Treap.Node) void {
    const node = tree orelse return;
    destroy(gpa, node.children[0]);
    destroy(gpa, node.children[1]);
    gpa.destroy(Entry.of(node));
}

fn mix(i: u64) u64 {
    var z = i +% 0x9e3779b97f4a7c15;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u64, args.next() orelse "1000", 10);

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;

    var treap: Treap = .{};
    defer destroy(gpa, treap.root);
    for (0..n) |i| {
        const entry = try gpa.create(Entry);
        entry.* = .{ .value = i };
        var slot = treap.getEntryFor(mix(i));
        slot.set(&entry.node);
    }

    var count: u64 = 0;
    var sum: u64 = 0;
    for (0..n) |j| {
        if (treap.getEntryFor(mix(mix(2 * n + j) % (2 * n))).node) |node| {
            count += 1;
            sum += Entry.of(node).value;
        }
    }
    try out.print("found {} {}\n", .{ count, sum });

    const width = std.math.maxInt(u64) / n * 10;
    count = 0;
    sum = 0;
    for (0..n) |j| {
        const low = mix(3 * n + j) / 2;
        var at = firstFrom(&treap, low);
        while (at) |node| : (at = node.next()) {
            if (node.key >= low + width) break;
            count += 1;
            sum += Entry.of(node).value;
        }
    }
    try out.print("in ranges {} {}\n", .{ count, sum });

    var even: u64 = 0;
    while (even < n) : (even += 2) {
        var slot = treap.getEntryFor(mix(even));
        const node = slot.node orelse continue;
        slot.set(null);
        gpa.destroy(Entry.of(node));
    }
    count = 0;
    sum = 0;
    var entries = treap.inorderIterator();
    while (entries.next()) |node| {
        count += 1;
        sum = sum *% 31 +% Entry.of(node).value;
    }
    try out.print("left {} {}\n", .{ count, sum });
    try out.flush();
}
