// Cfold: n times, build a sum of 2^16 leaves, reassociate it to the right and fold
// its constants, and add up its value before and after.
// Zig after Koka's test/bench/cpp/cfold.cpp (Apache-2.0), by way of this repo's C:
// the work of Koka's koka/cfold.kk `test`, n times at depth 16, round i starting
// the leaves' numbers from i, and the two values summed over the rounds.
// Constants are folded all the way down, as the Koka does, and each node counts
// the trees that hold it, since they share their parts, so each round's trees
// are freed.

const std = @import("std");
const Allocator = std.mem.Allocator;

const Op = enum { add, mul };

const Expr = struct {
    rc: usize = 1,
    body: union(enum) {
        val: i64,
        variable: i64,
        binary: struct { op: Op, left: *Expr, right: *Expr },
    },

    fn value(e: *const Expr) ?i64 {
        return if (e.body == .val) e.body.val else null;
    }

    // The operands of `e` where it is an `op`.
    fn operands(e: *const Expr, op: Op) ?[2]*Expr {
        return switch (e.body) {
            .binary => |b| if (b.op == op) .{ b.left, b.right } else null,
            else => null,
        };
    }
};

const Exprs = struct {
    gpa: Allocator,

    fn dup(_: Exprs, e: *Expr) *Expr {
        e.rc += 1;
        return e;
    }

    fn drop(exprs: Exprs, e: *Expr) void {
        e.rc -= 1;
        if (e.rc > 0) return;
        if (e.body == .binary) {
            exprs.drop(e.body.binary.left);
            exprs.drop(e.body.binary.right);
        }
        exprs.gpa.destroy(e);
    }

    fn val(exprs: Exprs, v: i64) !*Expr {
        const e = try exprs.gpa.create(Expr);
        e.* = .{ .body = .{ .val = v } };
        return e;
    }

    // A new node, which takes over the references `left` and `right`.
    fn binary(exprs: Exprs, op: Op, left: *Expr, right: *Expr) !*Expr {
        const e = try exprs.gpa.create(Expr);
        e.* = .{ .body = .{ .binary = .{ .op = op, .left = left, .right = right } } };
        return e;
    }

    fn make(exprs: Exprs, n: u32, v: i64) Allocator.Error!*Expr {
        if (n == 0) {
            if (v != 0) return exprs.val(v);
            const e = try exprs.gpa.create(Expr);
            e.* = .{ .body = .{ .variable = 1 } };
            return e;
        }
        return exprs.binary(.add, try exprs.make(n - 1, v + 1), try exprs.make(n - 1, if (v == 0) 0 else v - 1));
    }

    // Takes over the references `e1` and `e2`.
    fn append(exprs: Exprs, op: Op, e1: *Expr, e2: *Expr) Allocator.Error!*Expr {
        const x = e1.operands(op) orelse return exprs.binary(op, e1, e2);
        const res = try exprs.binary(op, exprs.dup(x[0]), try exprs.append(op, exprs.dup(x[1]), e2));
        exprs.drop(e1);
        return res;
    }

    fn reassoc(exprs: Exprs, e: *Expr) Allocator.Error!*Expr {
        return switch (e.body) {
            .binary => |b| exprs.append(b.op, try exprs.reassoc(b.left), try exprs.reassoc(b.right)),
            else => exprs.dup(e),
        };
    }

    fn constFolding(exprs: Exprs, e: *Expr) Allocator.Error!*Expr {
        const b = switch (e.body) {
            .binary => |b| b,
            else => return exprs.dup(e),
        };
        const e1 = try exprs.constFolding(b.left);
        const e2 = try exprs.constFolding(b.right);
        const res = fold: {
            const v1 = e1.value() orelse return exprs.binary(b.op, e1, e2);
            if (e2.value()) |v2| break :fold try exprs.val(apply(b.op, v1, v2));
            const x = e2.operands(b.op) orelse return exprs.binary(b.op, e1, e2);
            if (x[1].value()) |v| break :fold try exprs.binary(b.op, try exprs.val(apply(b.op, v1, v)), exprs.dup(x[0]));
            if (x[0].value()) |v| break :fold try exprs.binary(b.op, try exprs.val(apply(b.op, v1, v)), exprs.dup(x[1]));
            return exprs.binary(b.op, e1, e2);
        };
        exprs.drop(e1);
        exprs.drop(e2);
        return res;
    }
};

fn apply(op: Op, a: i64, b: i64) i64 {
    return switch (op) {
        .add => a +% b,
        .mul => a *% b,
    };
}

fn eval(e: *const Expr) i64 {
    return switch (e.body) {
        .variable => 0,
        .val => |v| v,
        .binary => |b| apply(b.op, eval(b.left), eval(b.right)),
    };
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(i64, args.next() orelse return error.Usage, 10);

    const exprs: Exprs = .{ .gpa = init.gpa };
    var v1: i64 = 0;
    var v2: i64 = 0;
    var i: i64 = 1;
    while (i <= n) : (i += 1) {
        const e = try exprs.make(16, i);
        v1 +%= eval(e);
        const r = try exprs.reassoc(e);
        const f = try exprs.constFolding(r);
        v2 +%= eval(f);
        exprs.drop(f);
        exprs.drop(r);
        exprs.drop(e);
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n", .{ v1, v2 });
    try stdout.interface.flush();
}
