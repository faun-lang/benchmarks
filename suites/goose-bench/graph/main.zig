// Graph: add eight edges per vertex one at a time, then search it breadth first from four vertices.
// This repo's Zig, after Goose's bench/goose/graph.goose (Apache-2.0): each
// vertex keeps a growing list of its edges. Uses ../../../lib/rng/rng.zig.

const std = @import("std");
const rng = @import("rng");

const degree = 8;
const sources = 4;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const nv = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);
    const ne = nv * degree;

    const adj = try gpa.alloc(std.ArrayList(u32), nv);
    defer {
        for (adj) |*edges| edges.deinit(gpa);
        gpa.free(adj);
    }
    @memset(adj, .empty);
    var r: rng.Stream = .init(12345);
    for (0..ne) |_| {
        const s = r.take();
        try adj[s % nv].append(gpa, @intCast((s >> 24) % nv));
    }

    const dist = try gpa.alloc(i32, nv);
    defer gpa.free(dist);
    var queue: std.ArrayList(u32) = try .initCapacity(gpa, nv);
    defer queue.deinit(gpa);
    var total: i64 = 0;
    var seeds: rng.Stream = .init(999);
    for (0..sources) |_| {
        const src = seeds.below(nv);
        @memset(dist, -1);
        queue.clearRetainingCapacity();
        dist[src] = 0;
        try queue.append(gpa, @intCast(src));
        var head: usize = 0;
        while (head < queue.items.len) : (head += 1) {
            const u = queue.items[head];
            const d = dist[u];
            total += d;
            for (adj[u].items) |w| {
                if (dist[w] < 0) {
                    dist[w] = d + 1;
                    try queue.append(gpa, w);
                }
            }
        }
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n", .{ nv + ne, total });
    try stdout.interface.flush();
}
