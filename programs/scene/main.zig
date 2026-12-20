// Scene: move nodes of a tree that turn and shift what is under them, placing every node anew each frame.
const std = @import("std");
const Allocator = std.mem.Allocator;

const frames = 100;
const moves = 100;

/// A turn by the angle whose cosine and sine are `c` and `s`, then a shift by `x` and `y`.
const Transform = struct {
    c: f64,
    s: f64,
    x: f64,
    y: f64,

    const identity: Transform = .{ .c = 1, .s = 0, .x = 0, .y = 0 };

    fn init(r: u64) Transform {
        const a = @as(f64, @floatFromInt(r % 64)) - 31.5;
        const b = @as(f64, @floatFromInt((r >> 8) % 64)) - 31.5;
        const length = @sqrt(a * a + b * b);
        return .{
            .c = a / length,
            .s = b / length,
            .x = @as(f64, @floatFromInt((r >> 16) % 64)) - 32,
            .y = @as(f64, @floatFromInt((r >> 24) % 64)) - 32,
        };
    }

    /// `local` carried out, and then `t`.
    fn then(t: Transform, local: Transform) Transform {
        return .{
            .c = t.c * local.c - t.s * local.s,
            .s = t.s * local.c + t.c * local.s,
            .x = t.c * local.x - t.s * local.y + t.x,
            .y = t.s * local.x + t.c * local.y + t.y,
        };
    }
};

/// SplitMix64.
const Random = struct {
    state: u64,

    fn next(r: *Random) u64 {
        r.state +%= 0x9e3779b97f4a7c15;
        var z = r.state;
        z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
        z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
        return z ^ (z >> 31);
    }
};

const Node = struct {
    local: Transform,
    world: Transform = .identity,
    children: []*Node,

    fn build(gpa: Allocator, random: *Random, depth: u64, nodes: *u64) !*Node {
        const r = random.next();
        const node = try gpa.create(Node);
        const count = if (depth > 0) 1 + (r >> 32) % 4 else 0;
        node.* = .{ .local = .init(r), .children = try gpa.alloc(*Node, count) };
        nodes.* += 1;
        for (node.children) |*child| child.* = try build(gpa, random, depth - 1, nodes);
        return node;
    }

    fn deinit(node: *Node, gpa: Allocator) void {
        for (node.children) |child| child.deinit(gpa);
        gpa.free(node.children);
        gpa.destroy(node);
    }

    /// Places the node and those under it, returning the sum of the whole parts of each one's x + y.
    fn place(node: *Node, parent: Transform) i64 {
        node.world = parent.then(node.local);
        var sum: i64 = @intFromFloat(node.world.x + node.world.y);
        for (node.children) |child| sum += child.place(node.world);
        return sum;
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const depth = try std.fmt.parseInt(u64, args.next() orelse "1", 10);

    var random: Random = .{ .state = 42 };
    var nodes: u64 = 0;
    const root = try Node.build(gpa, &random, depth, &nodes);
    defer root.deinit(gpa);
    var total: i64 = 0;
    for (0..frames) |_| {
        for (0..moves) |_| {
            var node = root;
            var steps = random.next() % (depth + 1);
            while (steps > 0 and node.children.len > 0) : (steps -= 1) {
                node = node.children[random.next() % node.children.len];
            }
            node.local = .init(random.next());
        }
        total += root.place(.identity);
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {}\n", .{ nodes, total });
    try stdout.interface.flush();
}
