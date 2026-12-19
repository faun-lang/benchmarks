// Calc: write small expressions, damage a quarter, parse each into a tree and work it out.
// This repo's Zig, after Goose's bench/goose/calc.goose (Apache-2.0): each node
// is an allocation of its own, an error is one of Zig's errors, and the tree
// is freed after each expression, however it ends.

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

const CalcError = error{ Eof, Paren, Token, DivideByZero } || Allocator.Error;

fn emitNum(gpa: Allocator, text: *std.ArrayList(u8), v: u64) !void {
    if (v >= 10) try text.append(gpa, '0' + @as(u8, @intCast(v / 10)));
    try text.append(gpa, '0' + @as(u8, @intCast(v % 10)));
}

fn generate(gpa: Allocator, text: *std.ArrayList(u8), depth: u64, seed: u64) !u64 {
    var r = next(seed);
    const k = r % 8;
    if (depth == 0 or k == 0) {
        try emitNum(gpa, text, 1 + (r >> 8) % 99);
        return r;
    }
    if (k == 1) {
        try text.append(gpa, '-');
        return generate(gpa, text, depth - 1, r);
    }
    if (k == 2) {
        try text.append(gpa, '(');
        r = try generate(gpa, text, depth - 1, r);
        try text.append(gpa, ')');
        return r;
    }
    r = try generate(gpa, text, depth - 1, r);
    try text.appendSlice(gpa, &.{ ' ', "+-*/"[(r >> 16) % 4], ' ' });
    return generate(gpa, text, depth - 1, next(r));
}

fn corrupt(gpa: Allocator, text: *std.ArrayList(u8), seed: u64) !void {
    switch (seed % 16) {
        0 => {
            if (std.mem.lastIndexOfScalar(u8, text.items, ')')) |i| {
                text.items[i] = ' ';
            } else {
                text.items[0] = '#';
            }
        },
        1 => text.items[(seed >> 8) % text.items.len] = '#',
        2 => text.shrinkRetainingCapacity(text.items.len / 2),
        3 => try text.appendSlice(gpa, " / 0"),
        else => {},
    }
}

const Expr = union(enum) {
    num: u64,
    neg: *Expr,
    paren: *Expr,
    bin: struct { op: u8, l: *Expr, r: *Expr },

    fn deinit(e: *Expr, gpa: Allocator) void {
        switch (e.*) {
            .num => {},
            .neg, .paren => |o| o.deinit(gpa),
            .bin => |b| {
                b.l.deinit(gpa);
                b.r.deinit(gpa);
            },
        }
        gpa.destroy(e);
    }

    fn eval(e: *const Expr) CalcError!u64 {
        switch (e.*) {
            .num => |v| return v,
            .neg => |o| return 0 -% try o.eval(),
            .paren => |o| return o.eval(),
            .bin => |b| {
                const x = try b.l.eval();
                const y = try b.r.eval();
                return switch (b.op) {
                    '+' => x +% y,
                    '-' => x -% y,
                    '*' => x *% y,
                    else => if (y == 0) error.DivideByZero else x / y,
                };
            },
        }
    }
};

const Parser = struct {
    gpa: Allocator,
    t: []const u8,
    pos: usize = 0,

    fn skip(p: *Parser) void {
        while (p.pos < p.t.len and p.t[p.pos] == ' ') p.pos += 1;
    }

    fn make(p: *Parser, e: Expr) !*Expr {
        const made = try p.gpa.create(Expr);
        made.* = e;
        return made;
    }

    // Operators of one precedence, `ops`, between operands that `operand` parses.
    fn chain(p: *Parser, comptime ops: []const u8, comptime operand: fn (*Parser) CalcError!*Expr) CalcError!*Expr {
        var lhs = try operand(p);
        errdefer lhs.deinit(p.gpa);
        while (true) {
            p.skip();
            if (p.pos >= p.t.len) break;
            const op = p.t[p.pos];
            if (std.mem.indexOfScalar(u8, ops, op) == null) break;
            p.pos += 1;
            const rhs = try operand(p);
            errdefer rhs.deinit(p.gpa);
            lhs = try p.make(.{ .bin = .{ .op = op, .l = lhs, .r = rhs } });
        }
        return lhs;
    }

    fn expr(p: *Parser) CalcError!*Expr {
        return p.chain("+-", term);
    }

    fn term(p: *Parser) CalcError!*Expr {
        return p.chain("*/", factor);
    }

    fn factor(p: *Parser) CalcError!*Expr {
        p.skip();
        if (p.pos >= p.t.len) return error.Eof;
        const c = p.t[p.pos];
        if (std.ascii.isDigit(c)) {
            var v: u64 = 0;
            while (p.pos < p.t.len and std.ascii.isDigit(p.t[p.pos])) : (p.pos += 1) {
                v = v * 10 + (p.t[p.pos] - '0');
            }
            return p.make(.{ .num = v });
        }
        if (c == '-') {
            p.pos += 1;
            const f = try p.factor();
            errdefer f.deinit(p.gpa);
            return p.make(.{ .neg = f });
        }
        if (c != '(') return error.Token;
        p.pos += 1;
        const e = try p.expr();
        errdefer e.deinit(p.gpa);
        p.skip();
        if (p.pos >= p.t.len or p.t[p.pos] != ')') return error.Paren;
        p.pos += 1;
        return p.make(.{ .paren = e });
    }

    // One input: parse it, insist the whole text was consumed, evaluate it.
    fn run(p: *Parser) CalcError!u64 {
        const root = try p.expr();
        defer root.deinit(p.gpa);
        p.skip();
        if (p.pos != p.t.len) return error.Token;
        return root.eval();
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);

    var text: std.ArrayList(u8) = .empty;
    defer text.deinit(gpa);
    var seed: u64 = 12345;
    var ok: i64 = 0;
    var eof: i64 = 0;
    var paren: i64 = 0;
    var token: i64 = 0;
    var div0: i64 = 0;
    var sum: u64 = 0;
    var chars: usize = 0;
    for (0..n) |_| {
        seed = next(seed);
        text.clearRetainingCapacity();
        const s = try generate(gpa, &text, 3 + seed % 4, seed >> 8);
        try corrupt(gpa, &text, s);
        chars += text.items.len;
        var p: Parser = .{ .gpa = gpa, .t = text.items };
        if (p.run()) |v| {
            ok += 1;
            sum = sum *% 31 +% v;
        } else |err| switch (err) {
            error.Eof => eof += 1,
            error.Paren => paren += 1,
            error.Token => token += 1,
            error.DivideByZero => div0 += 1,
            error.OutOfMemory => return err,
        }
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n{d}\n{d}\n{d}\n{d}\n{d}\n", .{ chars, ok, eof, paren, token, div0, sum });
    try stdout.interface.flush();
}
