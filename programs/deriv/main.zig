// Deriv: differentiate x^x n times, simplifying as it goes, and count the leaves
// of each derivative.
// Zig after Koka's test/bench/cpp/deriv.cpp (Apache-2.0), by way of this repo's
// C: its size is the number of derivatives, where upstream fixes it at 10. Nodes
// are shared between derivatives and, as upstream frees nothing, come from an
// arena freed when the program ends.

const std = @import("std");
const Allocator = std.mem.Allocator;

const Expr = union(enum) {
    val: i64,
    variable: []const u8,
    add: [2]*const Expr,
    mul: [2]*const Expr,
    pow: [2]*const Expr,
    ln: *const Expr,

    fn isVal(e: *const Expr, n: i64) bool {
        return e.* == .val and e.val == n;
    }
};

const Deriver = struct {
    arena: Allocator,

    fn make(d: Deriver, e: Expr) !*const Expr {
        const made = try d.arena.create(Expr);
        made.* = e;
        return made;
    }

    fn add(d: Deriver, x: *const Expr, y: *const Expr) !*const Expr {
        if (x.* == .val and y.* == .val) return d.make(.{ .val = x.val +% y.val });
        if (x.isVal(0)) return y;
        if (y.isVal(0)) return x;
        if (y.* == .val) return d.add(y, x);
        if (x.* == .val and y.* == .add and y.add[0].* == .val)
            return d.add(try d.make(.{ .val = x.val +% y.add[0].val }), y.add[1]);
        if (y.* == .add and y.add[0].* == .val) return d.add(y.add[0], try d.add(x, y.add[1]));
        if (x.* == .add) return d.add(x.add[0], try d.add(x.add[1], y));
        return d.make(.{ .add = .{ x, y } });
    }

    fn mul(d: Deriver, x: *const Expr, y: *const Expr) !*const Expr {
        if (x.* == .val and y.* == .val) return d.make(.{ .val = x.val *% y.val });
        if (x.isVal(0) or y.isVal(0)) return d.make(.{ .val = 0 });
        if (x.isVal(1)) return y;
        if (y.isVal(1)) return x;
        if (y.* == .val) return d.mul(y, x);
        if (x.* == .val and y.* == .mul and y.mul[0].* == .val)
            return d.mul(try d.make(.{ .val = x.val *% y.mul[0].val }), y.mul[1]);
        if (y.* == .mul and y.mul[0].* == .val) return d.mul(y.mul[0], try d.mul(x, y.mul[1]));
        if (x.* == .mul) return d.mul(x.mul[0], try d.mul(x.mul[1], y));
        return d.make(.{ .mul = .{ x, y } });
    }

    fn pow(d: Deriver, x: *const Expr, y: *const Expr) !*const Expr {
        if (x.* == .val and y.* == .val) return d.make(.{ .val = pown(x.val, y.val) });
        if (y.isVal(0)) return d.make(.{ .val = 1 });
        if (y.isVal(1)) return x;
        if (x.isVal(0)) return d.make(.{ .val = 0 });
        return d.make(.{ .pow = .{ x, y } });
    }

    fn ln(d: Deriver, n: *const Expr) !*const Expr {
        if (n.isVal(1)) return d.make(.{ .val = 0 });
        return d.make(.{ .ln = n });
    }

    // The derivative of `e` by `x`.
    fn derive(d: Deriver, x: []const u8, e: *const Expr) !*const Expr {
        switch (e.*) {
            .val => return d.make(.{ .val = 0 }),
            .variable => |name| return d.make(.{ .val = @intFromBool(std.mem.eql(u8, name, x)) }),
            .add => |fg| return d.add(try d.derive(x, fg[0]), try d.derive(x, fg[1])),
            .mul => |fg| return d.add(
                try d.mul(fg[0], try d.derive(x, fg[1])),
                try d.mul(fg[1], try d.derive(x, fg[0])),
            ),
            .pow => |fg| {
                const f = fg[0];
                const g = fg[1];
                return d.mul(try d.pow(f, g), try d.add(
                    try d.mul(try d.mul(g, try d.derive(x, f)), try d.pow(f, try d.make(.{ .val = -1 }))),
                    try d.mul(try d.ln(f), try d.derive(x, g)),
                ));
            },
            .ln => |f| return d.mul(try d.derive(x, f), try d.pow(f, try d.make(.{ .val = -1 }))),
        }
    }
};

fn pown(x: i64, n: i64) i64 {
    if (n == 0) return 1;
    if (n == 1) return x;
    const y = pown(x, @divTrunc(n, 2));
    return y *% y *% (if (@rem(n, 2) == 0) 1 else x);
}

fn count(e: *const Expr) i64 {
    return switch (e.*) {
        .val, .variable => 1,
        .add, .mul, .pow => |fg| count(fg[0]) + count(fg[1]),
        .ln => |f| count(f),
    };
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(i64, args.next() orelse return error.Usage, 10);

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;

    const d: Deriver = .{ .arena = init.arena.allocator() };
    const x = try d.make(.{ .variable = "x" });
    var e = try d.pow(x, x);
    var i: i64 = 0;
    while (i < n) : (i += 1) {
        e = try d.derive("x", e);
        try out.print("{d} count: {d}\n", .{ i + 1, count(e) });
    }
    try out.writeAll("done\n");
    try out.flush();
}
