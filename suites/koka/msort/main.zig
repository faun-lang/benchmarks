// Msort: sort a hundred linked lists of random numbers with Haskell's merge sort, each from a seed of its own.
// Zig after this repo's C translation of Koka's test/fip/src/msort/msort-std.kk
// (Apache-2.0): its size as an argument, a fixed hundred lists sorted, round
// i's made from seed i, and unsigned 32-bit numbers. The runs are kept in a list of Zig's, as Rust's
// and Go's are in a vector.

const std = @import("std");
const Allocator = std.mem.Allocator;

const Node = struct {
    value: u32,
    next: ?*Node = null,
};

const Runs = std.ArrayList(?*Node);

fn cons(gpa: Allocator, value: u32, next: ?*Node) !*Node {
    const node = try gpa.create(Node);
    node.* = .{ .value = value, .next = next };
    return node;
}

fn randList(gpa: Allocator, n: usize, start: u32) !?*Node {
    var seed = start;
    var head: ?*Node = null;
    var tail = &head;
    for (0..n) |_| {
        seed = 22695477 *% seed +% 1;
        const node = try cons(gpa, seed, null);
        tail.* = node;
        tail = &node.next;
    }
    return head;
}

fn reverse(list: ?*Node) ?*Node {
    var done: ?*Node = null;
    var at = list;
    while (at) |node| {
        at = node.next;
        node.next = done;
        done = node;
    }
    return done;
}

// Copies the list into runs: each strictly descending run is reversed as it is
// copied, and each ascending one is copied backwards and then reversed.
fn sequences(gpa: Allocator, list: ?*const Node) !Runs {
    var runs: Runs = .empty;
    var at = list;
    while (at) |xs| {
        var chain = try cons(gpa, xs.value, null);
        var b = xs.next;
        if (b != null and xs.value > b.?.value) {
            while (b) |y| : (b = y.next) {
                if (chain.value <= y.value) break;
                chain = try cons(gpa, y.value, chain);
            }
            try runs.append(gpa, chain);
        } else {
            while (b) |y| : (b = y.next) {
                if (chain.value > y.value) break;
                chain = try cons(gpa, y.value, chain);
            }
            try runs.append(gpa, reverse(chain));
        }
        at = b;
    }
    return runs;
}

fn merge(xs_start: ?*Node, ys_start: ?*Node) ?*Node {
    var xs = xs_start;
    var ys = ys_start;
    var head: ?*Node = null;
    var tail = &head;
    while (xs != null and ys != null) {
        const x = xs.?;
        const y = ys.?;
        if (x.value > y.value) {
            tail.* = y;
            ys = y.next;
            tail = &y.next;
        } else {
            tail.* = x;
            xs = x.next;
            tail = &x.next;
        }
    }
    tail.* = xs orelse ys;
    return head;
}

// Merge each pair of runs, in place in the list of runs.
fn mergePairs(runs: *Runs) void {
    var merged: usize = 0;
    var i: usize = 0;
    while (i < runs.items.len) : (i += 2) {
        runs.items[merged] = if (i + 1 < runs.items.len) merge(runs.items[i], runs.items[i + 1]) else runs.items[i];
        merged += 1;
    }
    runs.shrinkRetainingCapacity(merged);
}

fn mergeAll(gpa: Allocator, runs: *Runs) ?*Node {
    defer runs.deinit(gpa);
    while (runs.items.len > 1) mergePairs(runs);
    return runs.pop() orelse null;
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

    var total: u32 = 0;
    for (1..101) |i| {
        const xs = try randList(gpa, n, @intCast(i));
        var runs = try sequences(gpa, xs);
        const ys = mergeAll(gpa, &runs);
        total +%= last(ys, 0);
        destroy(gpa, ys);
        destroy(gpa, xs);
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("total: {d}\n", .{total});
    try stdout.interface.flush();
}
