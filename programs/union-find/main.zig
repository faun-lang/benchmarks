// Union-find: Kruskal's minimum spanning forest of a random graph, joined by union-find.
const std = @import("std");

const Edge = struct {
    weight: u64,
    from: u32,
    to: u32,

    fn lighter(_: void, a: Edge, b: Edge) bool {
        return a.weight < b.weight;
    }
};

var state: u64 = 0;

fn nextRandom() u64 {
    state +%= 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

// Path halving: each node passed points to its grandparent.
fn find(parent: []u32, start: u32) u32 {
    var x = start;
    while (parent[x] != x) {
        parent[x] = parent[parent[x]];
        x = parent[x];
    }
    return x;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u32, args.next() orelse "1000", 10);

    const edges = try gpa.alloc(Edge, 4 * @as(usize, n));
    defer gpa.free(edges);
    for (edges) |*edge| {
        edge.from = @intCast(nextRandom() % n);
        edge.to = @intCast(nextRandom() % n);
        edge.weight = nextRandom() % 1000000;
    }
    std.mem.sortUnstable(Edge, edges, {}, Edge.lighter);

    const parent = try gpa.alloc(u32, n);
    defer gpa.free(parent);
    const size = try gpa.alloc(u32, n);
    defer gpa.free(size);
    for (parent, size, 0..) |*p, *s, v| {
        p.* = @intCast(v);
        s.* = 1;
    }
    var total: u64 = 0;
    var joined: u32 = 0;
    for (edges) |edge| {
        var a = find(parent, edge.from);
        var b = find(parent, edge.to);
        if (a == b) continue;
        if (size[a] < size[b]) std.mem.swap(u32, &a, &b);
        parent[b] = a;
        size[a] += size[b];
        total += edge.weight;
        joined += 1;
    }
    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {} {}\n", .{ total, joined, n - joined });
    try stdout.interface.flush();
}
