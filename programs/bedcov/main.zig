// Bedcov: index random intervals in an implicit interval tree, then sum how much of each of as many other intervals they cover.
// Zig after plb2's src/c/bedcov.c (CC0), sorting by Zig's standard sort
// where C sorts by radix. plb2 has no Zig bedcov.

const std = @import("std");
const Allocator = std.mem.Allocator;

fn splitmix32(x: *u32) u32 {
    x.* +%= 0x9e3779b9;
    var z = x.*;
    z = (z ^ (z >> 16)) *% 0x21f0aaad;
    z = (z ^ (z >> 15)) *% 0x735a2d97;
    return z ^ (z >> 15);
}

const Interval = struct {
    st: i64,
    en: i64,
    max: i64 = 0,
    data: i64,

    fn lessThan(_: void, a: Interval, b: Interval) bool {
        return a.st < b.st;
    }
};

// Suppose there are N=2^(K+1)-1 sorted numbers in an array a[]. They
// implicitly form a complete binary tree of height K+1, leaves at level 0:
// the nodes at level k have their lowest k-1 bits all 1 and the k-th 0, a
// node x at level k has children x-2^(k-1) and x+2^(k-1), and its parent is
// x+2^k if its (k+1)-th bit is 0 and x-2^k if it is 1. Each node records the
// maximum end in the subtree below it. Where the numbers can't fill a
// complete tree, the parent of a node may not be in the array.
fn index(a: []Interval) ?u6 {
    if (a.len == 0) return null;
    const n = a.len;
    std.mem.sort(Interval, a, {}, Interval.lessThan);
    var last_i: usize = 0; // the rightmost node in the tree
    var last: i64 = 0; // the max value at node last_i
    var i: usize = 0;
    while (i < n) : (i += 2) { // leaves (i.e. at level 0)
        last_i = i;
        a[i].max = a[i].en;
        last = a[i].max;
    }
    var k: u6 = 1;
    while (@as(usize, 1) << k <= n) : (k += 1) { // process internal nodes in the bottom-up order
        const x = @as(usize, 1) << (k - 1);
        const step = x << 2;
        i = (x << 1) - 1; // the first node
        while (i < n) : (i += step) { // traverse all nodes at level k
            const el = a[i - x].max; // max value of the left child
            const er = if (i + x < n) a[i + x].max else last; // of the right child
            a[i].max = @max(a[i].en, el, er); // set the max value for node i
        }
        // last_i now points to the parent of the original last_i
        last_i = if (last_i >> k & 1 != 0) last_i - x else last_i + x;
        if (last_i < n and a[last_i].max > last) last = a[last_i].max; // update last accordingly
    }
    return k - 1;
}

const StackCell = struct {
    x: usize, // node
    k: u6, // level
    w: bool, // whether the left child has been processed
};

// The intervals of `a` that overlap [st, en), in order, in `b`.
fn overlap(gpa: Allocator, a: []const Interval, max_level: u6, st: i64, en: i64, b: *std.ArrayList(Interval)) !void {
    const n = a.len;
    b.clearRetainingCapacity();
    var stack: [64]StackCell = undefined;
    var t: usize = 0;
    stack[t] = .{ .x = (@as(usize, 1) << max_level) - 1, .k = max_level, .w = false }; // push the root
    t += 1;
    while (t > 0) {
        t -= 1;
        const z = stack[t];
        if (z.k <= 3) { // we are in a small subtree; traverse every node in this subtree
            const first = z.x >> z.k << z.k;
            const end = @min(first + (@as(usize, 1) << (z.k + 1)) - 1, n);
            var i = first;
            while (i < end and a[i].st < en) : (i += 1) {
                if (st < a[i].en) try b.append(gpa, a[i]); // if overlap, append
            }
        } else if (!z.w) { // if left child not processed
            const y = z.x - (@as(usize, 1) << (z.k - 1)); // the left child of z.x; y may be out of range
            stack[t] = .{ .x = z.x, .k = z.k, .w = true }; // re-add node z.x, its left child processed
            t += 1;
            if (y >= n or a[y].max > st) { // push the left child if y is out of range or may overlap
                stack[t] = .{ .x = y, .k = z.k - 1, .w = false };
                t += 1;
            }
        } else if (z.x < n and a[z.x].st < en) { // need to push the right child
            if (st < a[z.x].en) try b.append(gpa, a[z.x]); // test if z.x overlaps the query
            stack[t] = .{ .x = z.x + (@as(usize, 1) << (z.k - 1)), .k = z.k - 1, .w = false }; // push the right child
            t += 1;
        }
    }
}

fn generate(gpa: Allocator, n: usize, x: *u32, bit_st: u5, bit_len: u5) ![]Interval {
    const mask_st = (@as(u32, 1) << bit_st) - 1;
    const mask_len = (@as(u32, 1) << bit_len) - 1;
    const a = try gpa.alloc(Interval, n);
    for (a, 0..) |*interval, i| {
        const st: i64 = splitmix32(x) & mask_st;
        interval.* = .{ .st = st, .en = st + (splitmix32(x) & mask_len), .data = @intCast(i) };
    }
    return a;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000000", 10);

    var x: u32 = 11;
    const a1 = try generate(gpa, n, &x, 28, 14);
    defer gpa.free(a1);
    const a2 = try generate(gpa, n, &x, 28, 14);
    defer gpa.free(a2);
    var b: std.ArrayList(Interval) = .empty;
    defer b.deinit(gpa);

    var total: i64 = 0;
    if (index(a1)) |max_level| {
        for (a2) |query| {
            const st0 = query.st;
            const en0 = query.en;
            try overlap(gpa, a1, max_level, st0, en0, &b);
            if (b.items.len == 0) continue;
            var cov_st = @max(b.items[0].st, st0);
            var cov_en = @min(b.items[0].en, en0);
            var cov: i64 = 0;
            for (b.items[1..]) |found| {
                const st1 = @max(found.st, st0);
                const en1 = @min(found.en, en0);
                if (st1 > cov_en) {
                    cov += cov_en - cov_st;
                    cov_st = st1;
                    cov_en = en1;
                } else cov_en = @max(cov_en, en1);
            }
            cov += cov_en - cov_st;
            total += cov;
        }
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n", .{total});
    try stdout.interface.flush();
}
