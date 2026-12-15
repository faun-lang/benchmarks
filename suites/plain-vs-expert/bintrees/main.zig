// Bintrees: the benchmarks game's binary trees, as Goose measures it.
// This repo's Zig, after Goose's bench/goose/bintrees.goose (Apache-2.0): each
// node is an allocation of its own, and each tree is freed once checked.

const std = @import("std");
const Allocator = std.mem.Allocator;

const min_depth = 4;

const Node = struct {
    l: ?*Node = null,
    r: ?*Node = null,

    fn make(gpa: Allocator, depth: u32) !*Node {
        const n = try gpa.create(Node);
        n.* = .{};
        if (depth > 0) {
            n.l = try make(gpa, depth - 1);
            n.r = try make(gpa, depth - 1);
        }
        return n;
    }

    fn deinit(n: *Node, gpa: Allocator) void {
        if (n.l) |l| l.deinit(gpa);
        if (n.r) |r| r.deinit(gpa);
        gpa.destroy(n);
    }

    // The node count: a leaf counts 1.
    fn check(n: *const Node) i64 {
        const l = n.l orelse return 1;
        const r = n.r orelse return 1;
        return 1 + l.check() + r.check();
    }
};

// Build, check, free.
fn treeCheck(gpa: Allocator, depth: u32) !i64 {
    const root = try Node.make(gpa, depth);
    defer root.deinit(gpa);
    return root.check();
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const max_depth = try std.fmt.parseInt(u32, args.next() orelse return error.Usage, 10);

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;

    try out.print("{d}\n", .{try treeCheck(gpa, max_depth + 1)}); // The stretch tree.
    const long = try Node.make(gpa, max_depth);
    defer long.deinit(gpa);
    var d: u32 = min_depth;
    while (d <= max_depth) : (d += 2) {
        const iterations = @as(i64, 1) << @intCast(max_depth - d + min_depth);
        var sum: i64 = 0;
        for (0..@intCast(iterations)) |_| sum += try treeCheck(gpa, d);
        try out.print("{d}\n{d}\n{d}\n", .{ iterations, d, sum });
    }
    try out.print("{d}\n", .{long.check()});
    try out.flush();
}
