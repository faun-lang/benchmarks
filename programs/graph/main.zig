// Graph: add random edges to a graph one at a time, then search it breadth first from a few vertices.
const std = @import("std");

const edges_per_vertex = 4;
const sources = 4;

var seed: u64 = 0;

/// SplitMix64, reduced below `n`.
fn random(n: u32) u32 {
    seed +%= 0x9e3779b97f4a7c15;
    var z = seed;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return @intCast((z ^ (z >> 31)) % n);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u32, args.next() orelse "1000", 10);

    const graph = try gpa.alloc(std.ArrayList(u32), n);
    defer {
        for (graph) |*neighbours| neighbours.deinit(gpa);
        gpa.free(graph);
    }
    @memset(graph, .empty);
    for (0..n * edges_per_vertex) |_| {
        const a = random(n);
        const b = random(n);
        try graph[a].append(gpa, b);
        try graph[b].append(gpa, a);
    }

    const distances = try gpa.alloc(i32, n);
    defer gpa.free(distances);
    const queue = try gpa.alloc(u32, n);
    defer gpa.free(queue);
    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    for (0..sources) |_| {
        const source = random(n);
        @memset(distances, -1);
        distances[source] = 0;
        queue[0] = source;
        var head: usize = 0;
        var tail: usize = 1;
        var total: u64 = 0;
        while (head < tail) : (head += 1) {
            const vertex = queue[head];
            total += @intCast(distances[vertex]);
            for (graph[vertex].items) |next| {
                if (distances[next] < 0) {
                    distances[next] = distances[vertex] + 1;
                    queue[tail] = next;
                    tail += 1;
                }
            }
        }
        try stdout.interface.print("{} {}\n", .{ tail, total });
    }
    try stdout.interface.flush();
}
