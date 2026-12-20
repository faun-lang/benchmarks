// Havlak: find the loops of random control-flow graphs by Havlak's algorithm.
const std = @import("std");
const Allocator = std.mem.Allocator;

const outer_loops = 50;

const Link = struct { from: u32, to: u32 };

const List = std.ArrayList(u32);

// A loop of ten blocks, three loops deep, as links between offsets from its first.
const base_loop = [_]Link{
    .{ .from = 0, .to = 1 }, .{ .from = 1, .to = 2 }, .{ .from = 1, .to = 3 },
    .{ .from = 2, .to = 4 }, .{ .from = 3, .to = 4 }, .{ .from = 4, .to = 5 },
    .{ .from = 5, .to = 6 }, .{ .from = 5, .to = 7 }, .{ .from = 6, .to = 8 },
    .{ .from = 7, .to = 8 }, .{ .from = 8, .to = 9 }, .{ .from = 8, .to = 5 },
    .{ .from = 4, .to = 1 }, .{ .from = 9, .to = 0 }, .{ .from = 9, .to = 10 },
};

var state: u64 = 0;

fn nextRandom() u64 {
    state +%= 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

// A loop from block `start` holding base loops and loops like itself, nested
// at most five deep; returns the block after it.
fn nest(gpa: Allocator, links: *std.ArrayList(Link), start: u32, depth: u32) error{OutOfMemory}!u32 {
    const top = start;
    var at = start + 1;
    try links.append(gpa, .{ .from = top, .to = at });
    var children = 1 + nextRandom() % 6;
    while (children > 0) : (children -= 1) {
        if (nextRandom() % 4 == 0 and depth < 5) {
            at = try nest(gpa, links, at, depth + 1);
        } else {
            for (base_loop) |link| try links.append(gpa, .{ .from = at + link.from, .to = at + link.to });
            at += 10;
        }
    }
    try links.append(gpa, .{ .from = at, .to = at + 1 });
    try links.append(gpa, .{ .from = at, .to = top });
    return at + 1;
}

// Depth-first numbering: each block's number, the blocks in the order numbered,
// and the last number beneath each.
const Search = struct {
    number: []?u32,
    order: []u32,
    last: []u32,
    numbered: u32 = 0,

    fn visit(s: *Search, successors: []const List, at: u32) void {
        const here = s.numbered;
        s.numbered += 1;
        s.number[at] = here;
        s.order[here] = at;
        for (successors[at].items) |next| {
            if (s.number[next] == null) s.visit(successors, next);
        }
        s.last[here] = s.numbered - 1;
    }
};

fn find(parent: []u32, x: u32) u32 {
    if (parent[x] != x) parent[x] = find(parent, parent[x]);
    return parent[x];
}

fn newLists(gpa: Allocator, count: usize) ![]List {
    const lists = try gpa.alloc(List, count);
    @memset(lists, .empty);
    return lists;
}

fn freeLists(gpa: Allocator, lists: []List) void {
    for (lists) |*list| list.deinit(gpa);
    gpa.free(lists);
}

const Found = struct { loops: u64 = 0, depths: u64 = 0 };

// The number of loops in the graph and the sum of their depths.
fn findLoops(gpa: Allocator, successors: []const List, predecessors: []const List) !Found {
    const count = successors.len;
    var s: Search = .{
        .number = try gpa.alloc(?u32, count),
        .order = try gpa.alloc(u32, count),
        .last = try gpa.alloc(u32, count),
    };
    defer gpa.free(s.number);
    defer gpa.free(s.order);
    defer gpa.free(s.last);
    @memset(s.number, null);
    s.visit(successors, 0);

    // Each block's predecessors by number: back from beneath it, or other.
    const back = try newLists(gpa, count);
    defer freeLists(gpa, back);
    const other = try newLists(gpa, count);
    defer freeLists(gpa, other);
    for (0..count) |w| {
        for (predecessors[s.order[w]].items) |predecessor| {
            const v = s.number[predecessor].?;
            if (w <= v and v <= s.last[w]) {
                try back[w].append(gpa, v);
            } else {
                try other[w].append(gpa, v);
            }
        }
    }

    const parent = try gpa.alloc(u32, count);
    defer gpa.free(parent);
    const header = try gpa.alloc(u32, count);
    defer gpa.free(header);
    const pooled = try gpa.alloc(bool, count);
    defer gpa.free(pooled);
    const is_header = try gpa.alloc(bool, count);
    defer gpa.free(is_header);
    for (parent, header, 0..) |*p, *h, w| {
        p.* = @intCast(w);
        h.* = @intCast(w);
    }
    @memset(pooled, false);
    @memset(is_header, false);
    var w: u32 = @intCast(count);
    while (w > 0) {
        w -= 1;
        var pool: List = .empty;
        defer pool.deinit(gpa);
        for (back[w].items) |v| {
            if (v == w) {
                is_header[w] = true;
                continue;
            }
            const x = find(parent, v);
            if (!pooled[x]) {
                pooled[x] = true;
                try pool.append(gpa, x);
            }
        }
        var i: usize = 0;
        while (i < pool.items.len) : (i += 1) {
            for (other[pool.items[i]].items) |predecessor| {
                const y = find(parent, predecessor);
                // A block outside the header's subtree would make the loop irreducible.
                if (y != w and w <= y and y <= s.last[w] and !pooled[y]) {
                    pooled[y] = true;
                    try pool.append(gpa, y);
                }
            }
        }
        if (pool.items.len > 0) is_header[w] = true;
        for (pool.items) |x| {
            parent[x] = w;
            header[x] = w;
        }
    }

    // A header's own header was numbered before it, so its depth is known.
    const depth = try gpa.alloc(u64, count);
    defer gpa.free(depth);
    var found: Found = .{};
    for (0..count) |v| {
        depth[v] = if (header[v] == v) 1 else depth[header[v]] + 1;
        if (is_header[v]) {
            found.loops += 1;
            found.depths += depth[v];
        }
    }
    return found;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const rounds = try std.fmt.parseInt(u32, args.next() orelse "1", 10);

    var total: Found = .{};
    var links: std.ArrayList(Link) = .empty;
    defer links.deinit(gpa);
    for (0..rounds) |_| {
        links.clearRetainingCapacity();
        try links.append(gpa, .{ .from = 0, .to = 2 });
        var at: u32 = 2;
        for (0..outer_loops) |_| at = try nest(gpa, &links, at, 1);
        try links.append(gpa, .{ .from = at, .to = 1 });

        const successors = try newLists(gpa, at + 1);
        defer freeLists(gpa, successors);
        const predecessors = try newLists(gpa, at + 1);
        defer freeLists(gpa, predecessors);
        for (links.items) |link| {
            try successors[link.from].append(gpa, link.to);
            try predecessors[link.to].append(gpa, link.from);
        }
        const found = try findLoops(gpa, successors, predecessors);
        total.loops += found.loops;
        total.depths += found.depths;
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {}\n", .{ total.loops, total.depths });
    try stdout.interface.flush();
}
