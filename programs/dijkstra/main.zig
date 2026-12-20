// Dijkstra: find the shortest paths from one node through a random graph with a binary heap.
const std = @import("std");

const degree = 6;

const Edge = struct { to: u32, weight: u32 };

const Entry = struct {
    distance: u64,
    node: u32,

    fn nearer(_: void, a: Entry, b: Entry) std.math.Order {
        return std.math.order(a.distance, b.distance);
    }
};

var seed: u64 = 0;

fn random() u32 {
    seed = seed *% 6364136223846793005 +% 1442695040888963407;
    return @intCast(seed >> 32);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u32, args.next() orelse "1000", 10);

    const edges = try gpa.alloc(Edge, n * degree);
    defer gpa.free(edges);
    for (0..n) |u| {
        for (0..degree) |k| {
            const to: u32 = if (k == 0) @intCast((u + 1) % n) else random() % n;
            edges[u * degree + k] = .{ .to = to, .weight = random() % 1000 + 1 };
        }
    }

    const distances = try gpa.alloc(u64, n);
    defer gpa.free(distances);
    @memset(distances, std.math.maxInt(u64));
    var heap: std.PriorityQueue(Entry, void, Entry.nearer) = .empty;
    defer heap.deinit(gpa);
    distances[0] = 0;
    try heap.push(gpa, .{ .distance = 0, .node = 0 });
    while (heap.pop()) |nearest| {
        // A node is pushed again each time a shorter path to it is found.
        if (nearest.distance > distances[nearest.node]) continue;
        for (edges[nearest.node * degree ..][0..degree]) |edge| {
            const distance = nearest.distance + edge.weight;
            if (distance < distances[edge.to]) {
                distances[edge.to] = distance;
                try heap.push(gpa, .{ .distance = distance, .node = edge.to });
            }
        }
    }

    var sum: u64 = 0;
    var largest: u64 = 0;
    for (distances) |distance| {
        sum += distance;
        largest = @max(largest, distance);
    }
    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {}\n", .{ sum, largest });
    try stdout.interface.flush();
}
