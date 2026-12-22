// Bedcov: find how much of each query interval a sorted array of intervals, indexed as a tree, covers.
const std = @import("std");

const Interval = struct {
    start: i64,
    end: i64,
    // The largest end in the subtree under the interval.
    max: i64 = 0,

    fn byStart(_: void, a: Interval, b: Interval) bool {
        return a.start < b.start;
    }
};

const SplitMix64 = struct {
    state: u64,

    fn next(s: *SplitMix64) u64 {
        s.state +%= 0x9e3779b97f4a7c15;
        var z = s.state;
        z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
        z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
        return z ^ (z >> 31);
    }

    fn intervals(s: *SplitMix64, gpa: std.mem.Allocator, n: usize) ![]Interval {
        const a = try gpa.alloc(Interval, n);
        for (a) |*interval| {
            const start: i64 = @intCast(s.next() >> 36);
            interval.* = .{ .start = start, .end = start + @as(i64, @intCast(s.next() >> 50)) };
        }
        return a;
    }
};

// Sorts the intervals and sets each one's `max`, the sorted array read as a
// complete binary tree whose leaves are the even positions. Returns the root's level.
fn build(a: []Interval) u6 {
    std.mem.sortUnstable(Interval, a, {}, Interval.byStart);
    const n = a.len;
    // The last node present on the tree's right edge, and its `max`, stand in
    // for a right child past the end of the array.
    var last_i: usize = 0;
    var last: i64 = 0;
    var i: usize = 0;
    while (i < n) : (i += 2) {
        a[i].max = a[i].end;
        last_i = i;
        last = a[i].end;
    }
    var k: u6 = 1;
    while (@as(usize, 1) << k <= n) : (k += 1) {
        const half = @as(usize, 1) << (k - 1);
        i = 2 * half - 1;
        while (i < n) : (i += 4 * half) {
            const right = if (i + half < n) a[i + half].max else last;
            a[i].max = @max(a[i].end, a[i - half].max, right);
        }
        last_i = if (last_i >> k & 1 == 1) last_i - half else last_i + half;
        if (last_i < n and a[last_i].max > last) last = a[last_i].max;
    }
    return k - 1;
}

// Appends the intervals under node x, at level k, that overlap [start, end), in order.
fn query(gpa: std.mem.Allocator, a: []const Interval, x: usize, k: u6, start: i64, end: i64, hits: *std.ArrayList(Interval)) !void {
    const n = a.len;
    if (k <= 3) {
        // A small subtree: scan it.
        const first = x >> k << k;
        const past = @min(first + (@as(usize, 2) << k) - 1, n);
        var i = first;
        while (i < past and a[i].start < end) : (i += 1) {
            if (start < a[i].end) try hits.append(gpa, a[i]);
        }
        return;
    }
    const half = @as(usize, 1) << (k - 1);
    if (x - half >= n or a[x - half].max > start) try query(gpa, a, x - half, k - 1, start, end, hits);
    if (x < n and a[x].start < end) {
        if (start < a[x].end) try hits.append(gpa, a[x]);
        try query(gpa, a, x + half, k - 1, start, end, hits);
    }
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000000", 10);

    var random: SplitMix64 = .{ .state = 11 };
    const index = try random.intervals(gpa, n);
    defer gpa.free(index);
    const queries = try random.intervals(gpa, n);
    defer gpa.free(queries);
    const levels = build(index);

    var hits: std.ArrayList(Interval) = .empty;
    defer hits.deinit(gpa);
    var overlaps: usize = 0;
    var covered: i64 = 0;
    for (queries) |q| {
        hits.clearRetainingCapacity();
        try query(gpa, index, (@as(usize, 1) << levels) - 1, levels, q.start, q.end, &hits);
        overlaps += hits.items.len;
        if (hits.items.len == 0) continue;
        // The hits come sorted by start, so they merge into runs from left to right.
        var from = @max(hits.items[0].start, q.start);
        var to = @min(hits.items[0].end, q.end);
        for (hits.items[1..]) |h| {
            const s = @max(h.start, q.start);
            const e = @min(h.end, q.end);
            if (s > to) {
                covered += to - from;
                from = s;
                to = e;
            } else {
                to = @max(to, e);
            }
        }
        covered += to - from;
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {}\n", .{ overlaps, covered });
    try stdout.interface.flush();
}
