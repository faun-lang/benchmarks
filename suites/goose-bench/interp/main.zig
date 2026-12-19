// Interp: build an arithmetic expression tree, and evaluate it eight times.
// This repo's Zig, after Goose's bench/goose/interp.goose (Apache-2.0): each
// node is an allocation of its own, a tagged union of four kinds.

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

const passes = 8;
const m = 1000003; // Keeps every value in range: no overflow.

const Expr = union(enum) {
    num: i32,
    add: [2]*Expr,
    mul: [2]*Expr,
    neg: *Expr,

    fn build(gpa: Allocator, count: *i64, depth: u32, seed: u64) !*Expr {
        const s = next(seed);
        count.* += 1;
        const e = try gpa.create(Expr);
        if (depth == 0) {
            e.* = .{ .num = @intCast(s % 1000) };
            return e;
        }
        const k = s % 8;
        if (k < 1) {
            e.* = .{ .neg = try build(gpa, count, depth - 1, s) };
            return e;
        }
        const a = try build(gpa, count, depth - 1, s);
        const b = try build(gpa, count, depth - 1, next(s));
        e.* = if (k < 5) .{ .add = .{ a, b } } else .{ .mul = .{ a, b } };
        return e;
    }

    fn deinit(e: *Expr, gpa: Allocator) void {
        switch (e.*) {
            .num => {},
            .add, .mul => |operands| {
                operands[0].deinit(gpa);
                operands[1].deinit(gpa);
            },
            .neg => |operand| operand.deinit(gpa),
        }
        gpa.destroy(e);
    }

    fn eval(e: *const Expr, p: i64) i64 {
        return switch (e.*) {
            .num => |v| @mod(v + p, m),
            .add => |o| @mod(o[0].eval(p) + o[1].eval(p), m),
            .mul => |o| @mod(o[0].eval(p) * o[1].eval(p), m),
            .neg => |o| @mod(m - o.eval(p), m),
        };
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const depth = try std.fmt.parseInt(u32, args.next() orelse return error.Usage, 10);

    var count: i64 = 0;
    const root = try Expr.build(gpa, &count, depth, 12345);
    defer root.deinit(gpa);
    var total: i64 = 0;
    for (0..passes) |p| total = @mod(total + root.eval(@intCast(p)), m);

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n", .{ count, total });
    try stdout.interface.flush();
}
