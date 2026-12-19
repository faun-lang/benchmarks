// Deriv: differentiate x^x again and again, simplifying as it goes.
const std = @import("std");
const Allocator = std.mem.Allocator;

// Expressions share their parts, so none is freed before the program ends.
const Expr = union(enum) {
    num: i64,
    x,
    add: [2]*const Expr,
    mul: [2]*const Expr,
    pow: [2]*const Expr,
    ln: *const Expr,

    fn is(e: *const Expr, n: i64) bool {
        return e.* == .num and e.num == n;
    }
};

const Builder = struct {
    gpa: Allocator,

    fn make(b: Builder, e: Expr) !*const Expr {
        const node = try b.gpa.create(Expr);
        node.* = e;
        return node;
    }

    fn num(b: Builder, n: i64) !*const Expr {
        return b.make(.{ .num = n });
    }

    fn add(b: Builder, f: *const Expr, g: *const Expr) !*const Expr {
        if (f.* == .num and g.* == .num) return b.num(f.num + g.num);
        if (f.is(0)) return g;
        if (g.is(0)) return f;
        if (g.* == .num) return b.add(g, f);
        if (g.* == .add and g.add[0].* == .num) {
            if (f.* == .num) return b.add(try b.num(f.num + g.add[0].num), g.add[1]);
            return b.add(g.add[0], try b.add(f, g.add[1]));
        }
        if (f.* == .add) return b.add(f.add[0], try b.add(f.add[1], g));
        return b.make(.{ .add = .{ f, g } });
    }

    fn mul(b: Builder, f: *const Expr, g: *const Expr) !*const Expr {
        if (f.* == .num and g.* == .num) return b.num(f.num * g.num);
        if (f.is(0) or g.is(0)) return b.num(0);
        if (f.is(1)) return g;
        if (g.is(1)) return f;
        if (g.* == .num) return b.mul(g, f);
        if (g.* == .mul and g.mul[0].* == .num) {
            if (f.* == .num) return b.mul(try b.num(f.num * g.mul[0].num), g.mul[1]);
            return b.mul(g.mul[0], try b.mul(f, g.mul[1]));
        }
        if (f.* == .mul) return b.mul(f.mul[0], try b.mul(f.mul[1], g));
        return b.make(.{ .mul = .{ f, g } });
    }

    fn pow(b: Builder, f: *const Expr, g: *const Expr) !*const Expr {
        if (g.is(0)) return b.num(1);
        if (g.is(1)) return f;
        return b.make(.{ .pow = .{ f, g } });
    }

    fn derivative(b: Builder, e: *const Expr) !*const Expr {
        return switch (e.*) {
            .num => b.num(0),
            .x => b.num(1),
            .add => |p| b.add(try b.derivative(p[0]), try b.derivative(p[1])),
            .mul => |p| b.add(try b.mul(p[0], try b.derivative(p[1])), try b.mul(p[1], try b.derivative(p[0]))),
            .pow => |p| b.mul(e, try b.add(
                try b.mul(try b.mul(p[1], try b.derivative(p[0])), try b.pow(p[0], try b.num(-1))),
                try b.mul(try b.make(.{ .ln = p[0] }), try b.derivative(p[1])),
            )),
            .ln => |f| b.mul(try b.derivative(f), try b.pow(f, try b.num(-1))),
        };
    }
};

fn leaves(e: *const Expr) u64 {
    return switch (e.*) {
        .num, .x => 1,
        .add, .mul, .pow => |p| leaves(p[0]) + leaves(p[1]),
        .ln => |f| leaves(f),
    };
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "5", 10);

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const b: Builder = .{ .gpa = init.gpa };
    const x = try b.make(.x);
    var e = try b.pow(x, x);
    for (0..n) |_| {
        e = try b.derivative(e);
        try stdout.interface.print("{}\n", .{leaves(e)});
    }
    try stdout.interface.flush();
}
