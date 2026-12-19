// The expression problem: three kinds of expression, three operations on them.
const std = @import("std");
const Allocator = std.mem.Allocator;

const Expr = union(enum) {
    number: u64,
    add: [2]*Expr,
    multiply: [2]*Expr,
};

fn count(expr: *const Expr) usize {
    return switch (expr.*) {
        .number => 1,
        .add, .multiply => |parts| 1 + count(parts[0]) + count(parts[1]),
    };
}

fn evaluate(expr: *const Expr) u64 {
    return switch (expr.*) {
        .number => |n| n,
        .add => |parts| evaluate(parts[0]) +% evaluate(parts[1]),
        .multiply => |parts| evaluate(parts[0]) *% evaluate(parts[1]),
    };
}

fn is(expr: *const Expr, n: u64) bool {
    return expr.* == .number and expr.number == n;
}

fn make(gpa: Allocator, expr: Expr) !*Expr {
    const made = try gpa.create(Expr);
    made.* = expr;
    return made;
}

fn destroy(gpa: Allocator, expr: *Expr) void {
    switch (expr.*) {
        .number => {},
        .add, .multiply => |parts| {
            destroy(gpa, parts[0]);
            destroy(gpa, parts[1]);
        },
    }
    gpa.destroy(expr);
}

fn keep(gpa: Allocator, kept: *Expr, dropped: *Expr) *Expr {
    destroy(gpa, dropped);
    return kept;
}

fn simplify(gpa: Allocator, expr: *const Expr) !*Expr {
    switch (expr.*) {
        .number => |n| return make(gpa, .{ .number = n }),
        .add => |parts| {
            const a = try simplify(gpa, parts[0]);
            const b = try simplify(gpa, parts[1]);
            if (is(a, 0)) return keep(gpa, b, a);
            if (is(b, 0)) return keep(gpa, a, b);
            return make(gpa, .{ .add = .{ a, b } });
        },
        .multiply => |parts| {
            const a = try simplify(gpa, parts[0]);
            const b = try simplify(gpa, parts[1]);
            if (is(a, 0) or is(b, 1)) return keep(gpa, a, b);
            if (is(b, 0) or is(a, 1)) return keep(gpa, b, a);
            return make(gpa, .{ .multiply = .{ a, b } });
        },
    }
}

fn next(seed: u64) u64 {
    return seed *% 6364136223846793005 +% 1442695040888963407;
}

fn build(gpa: Allocator, depth: u32, seed: u64) !*Expr {
    if (depth == 0) return make(gpa, .{ .number = (seed >> 33) % 4 });
    const a = try build(gpa, depth - 1, next(seed));
    const b = try build(gpa, depth - 1, next(seed +% 1));
    if ((seed >> 40) % 2 == 0) return make(gpa, .{ .add = .{ a, b } });
    return make(gpa, .{ .multiply = .{ a, b } });
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const depth = try std.fmt.parseInt(u32, args.next() orelse "1", 10);

    const expr = try build(gpa, depth, 1);
    defer destroy(gpa, expr);
    const simple = try simplify(gpa, expr);
    defer destroy(gpa, simple);

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} parts make {}\n", .{ count(expr), evaluate(expr) });
    try stdout.interface.print("{} parts make {}\n", .{ count(simple), evaluate(simple) });
    try stdout.interface.flush();
}
