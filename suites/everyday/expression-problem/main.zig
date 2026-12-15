// The expression problem: three kinds of expression, three operations on them.

const std = @import("std");
const Allocator = std.mem.Allocator;

const Expr = union(enum) {
    number: u64,
    add: [2]*const Expr,
    multiply: [2]*const Expr,
};

fn count(expr: *const Expr) usize {
    return switch (expr.*) {
        .number => 1,
        .add, .multiply => |operands| 1 + count(operands[0]) + count(operands[1]),
    };
}

fn evaluate(expr: *const Expr) u64 {
    return switch (expr.*) {
        .number => |n| n,
        .add => |operands| evaluate(operands[0]) +% evaluate(operands[1]),
        .multiply => |operands| evaluate(operands[0]) *% evaluate(operands[1]),
    };
}

fn isNumber(expr: *const Expr, n: u64) bool {
    return expr.* == .number and expr.number == n;
}

fn make(gpa: Allocator, expr: Expr) !*const Expr {
    const made = try gpa.create(Expr);
    made.* = expr;
    return made;
}

// A simpler expression of the same value, made anew: the original is kept.
fn simplify(gpa: Allocator, expr: *const Expr) !*const Expr {
    switch (expr.*) {
        .number => |n| return make(gpa, .{ .number = n }),
        .add => |operands| {
            const a = try simplify(gpa, operands[0]);
            const b = try simplify(gpa, operands[1]);
            if (isNumber(a, 0)) return free(gpa, a, b);
            if (isNumber(b, 0)) return free(gpa, b, a);
            return make(gpa, .{ .add = .{ a, b } });
        },
        .multiply => |operands| {
            const a = try simplify(gpa, operands[0]);
            const b = try simplify(gpa, operands[1]);
            if (isNumber(a, 0)) return free(gpa, b, a);
            if (isNumber(b, 0)) return free(gpa, a, b);
            if (isNumber(a, 1)) return free(gpa, a, b);
            if (isNumber(b, 1)) return free(gpa, b, a);
            return make(gpa, .{ .multiply = .{ a, b } });
        },
    }
}

// Free `dropped` and return `kept`.
fn free(gpa: Allocator, dropped: *const Expr, kept: *const Expr) *const Expr {
    destroy(gpa, dropped);
    return kept;
}

fn destroy(gpa: Allocator, expr: *const Expr) void {
    switch (expr.*) {
        .number => {},
        .add, .multiply => |operands| {
            destroy(gpa, operands[0]);
            destroy(gpa, operands[1]);
        },
    }
    gpa.destroy(expr);
}

// An expression `depth` deep, its shape and numbers picked by `seed`.
fn build(gpa: Allocator, depth: u32, seed: u64) !*const Expr {
    if (depth == 0) return make(gpa, .{ .number = (seed >> 33) % 4 });
    const left = try build(gpa, depth - 1, next(seed));
    const right = try build(gpa, depth - 1, next(seed +% 1));
    if ((seed >> 40) % 2 == 0) return make(gpa, .{ .add = .{ left, right } });
    return make(gpa, .{ .multiply = .{ left, right } });
}

fn next(seed: u64) u64 {
    return seed *% 6364136223846793005 +% 1442695040888963407;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const depth = try std.fmt.parseInt(u32, args.next() orelse return error.Usage, 10);

    const expr = try build(gpa, depth, 1);
    defer destroy(gpa, expr);
    const simple = try simplify(gpa, expr);
    defer destroy(gpa, simple);

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("{d} parts make {d}\n", .{ count(expr), evaluate(expr) });
    try out.print("{d} parts make {d}\n", .{ count(simple), evaluate(simple) });
    try out.flush();
}
