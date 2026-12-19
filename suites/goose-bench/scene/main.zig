// Scene: build a tree of transforms, then for 16 frames move some nodes and work out where every node is.
// This repo's Zig, after Goose's bench/goose/scene.goose (Apache-2.0): each node
// is an allocation of its own with a list of its children, changed in place.
//

const std = @import("std");
const Allocator = std.mem.Allocator;

/// The xorshift64 state after `x`.
fn next(x: u64) u64 {
    var v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    return v;
}

const frames = 16;
const max_kids = 4;

const F3 = struct { x: f32, y: f32, z: f32 };

const Xf = struct {
    m: [9]f32,
    t: F3,

    const identity: Xf = .{ .m = .{ 1, 0, 0, 0, 1, 0, 0, 0, 1 }, .t = .{ .x = 0, .y = 0, .z = 0 } };

    // `parent` and then `local`.
    fn compose(p: Xf, l: Xf) Xf {
        var w: Xf = undefined;
        for (0..3) |i| {
            for (0..3) |j| {
                var s: f32 = 0;
                for (0..3) |k| s = s + p.m[i * 3 + k] * l.m[k * 3 + j];
                w.m[i * 3 + j] = s;
            }
        }
        w.t.x = p.m[0] * l.t.x + p.m[1] * l.t.y + p.m[2] * l.t.z + p.t.x;
        w.t.y = p.m[3] * l.t.x + p.m[4] * l.t.y + p.m[5] * l.t.z + p.t.y;
        w.t.z = p.m[6] * l.t.x + p.m[7] * l.t.y + p.m[8] * l.t.z + p.t.z;
        return w;
    }
};

// A quarter turn, or none, about one axis.
fn rotation(seed: u64) [9]f32 {
    const cs: [4][2]f32 = .{ .{ 1, 0 }, .{ 0, 1 }, .{ -1, 0 }, .{ 0, -1 } };
    const c = cs[(seed >> 8) % 4][0];
    const s = cs[(seed >> 8) % 4][1];
    return switch (seed % 3) {
        0 => .{ 1, 0, 0, 0, c, 0 - s, 0, s, c },
        1 => .{ c, 0, s, 0, 1, 0, 0 - s, 0, c },
        else => .{ c, 0 - s, 0, s, c, 0, 0, 0, 1 },
    };
}

const Node = struct {
    id: i32,
    local: Xf,
    world: Xf = .identity,
    kids: std.ArrayList(*Node) = .empty,

    fn build(gpa: Allocator, count: *i64, depth: u32, seed: u64) !*Node {
        const r = next(seed);
        const n = try gpa.create(Node);
        n.* = .{
            .id = @intCast(count.*),
            .local = .{
                .m = rotation(r),
                .t = .{ .x = @floatFromInt((r >> 16) % 9), .y = @floatFromInt((r >> 24) % 9), .z = @floatFromInt((r >> 32) % 9) },
            },
        };
        count.* += 1;
        if (depth == 0) return n;
        for (0..1 + (r >> 40) % max_kids) |i| {
            try n.kids.append(gpa, try build(gpa, count, depth - 1, next(r +% i)));
        }
        return n;
    }

    fn deinit(n: *Node, gpa: Allocator) void {
        for (n.kids.items) |kid| kid.deinit(gpa);
        n.kids.deinit(gpa);
        gpa.destroy(n);
    }

    fn update(n: *Node, parent: Xf) void {
        n.world = parent.compose(n.local);
        for (n.kids.items) |kid| kid.update(n.world);
    }

    fn animate(n: *Node, f: i64, step: f32) void {
        if (@mod(n.id, 7) == @mod(f, 7)) {
            n.local.t.x = step;
            n.local.t.z = 8 - step;
        }
        for (n.kids.items) |kid| kid.animate(f, step);
    }

    fn sumWorld(n: *const Node) i64 {
        var t: i64 = @intFromFloat(n.world.t.x + n.world.t.y + n.world.t.z);
        for (n.kids.items) |kid| t += kid.sumWorld();
        return t;
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const depth = try std.fmt.parseInt(u32, args.next() orelse return error.Usage, 10);

    var count: i64 = 0;
    const root = try Node.build(gpa, &count, depth, 12345);
    defer root.deinit(gpa);
    var total: i64 = 0;
    for (0..frames) |f| {
        const step: f32 = @floatFromInt(f % 5);
        root.animate(@intCast(f), step);
        root.update(.identity);
        total += root.sumWorld();
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n", .{ count, total });
    try stdout.interface.flush();
}
