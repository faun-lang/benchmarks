// Sexp: write a text of nested lists, parse it into trees, and walk them four times.
// This repo's Zig, after Goose's bench/goose/sexp.goose (Apache-2.0): each node
// is an allocation of its own, a list naming its last item and each item the
// one before, and each symbol is copied.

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

/// The lowercase letter a state picks.
fn letter(state: u64) u8 {
    return 'a' + @as(u8, @intCast(state % 26));
}

const depth = 4;
const passes = 4;

fn emitSym(gpa: Allocator, text: *std.ArrayList(u8), seed: u64) !void {
    var r = seed;
    for (0..3 + r % 12) |_| {
        r = next(r);
        try text.append(gpa, letter(r));
    }
}

fn generate(gpa: Allocator, text: *std.ArrayList(u8), level: u32, seed: u64) !u64 {
    var r = next(seed);
    if (level == 0 or r % 4 == 0) {
        if ((r >> 8) % 2 == 0) {
            try emitSym(gpa, text, r);
        } else {
            try text.print(gpa, "{d}", .{(r >> 16) % 100000});
        }
        try text.append(gpa, ' ');
        return r;
    }
    try text.append(gpa, '(');
    for (0..2 + (r >> 24) % 4) |_| r = try generate(gpa, text, level - 1, r);
    try text.appendSlice(gpa, ") ");
    return r;
}

const Node = struct {
    next: ?*Node,
    body: union(enum) {
        sym: []u8,
        num: i32,
        list: ?*Node,
    },

    fn deinit(n: *Node, gpa: Allocator) void {
        switch (n.body) {
            .sym => |name| gpa.free(name),
            .num => {},
            .list => |first| if (first) |item| item.deinitChain(gpa),
        }
        gpa.destroy(n);
    }

    fn deinitChain(first: *Node, gpa: Allocator) void {
        var at: ?*Node = first;
        while (at) |n| {
            at = n.next;
            n.deinit(gpa);
        }
    }

    fn walk(n: *const Node, p: i64) i64 {
        return switch (n.body) {
            .sym => |name| @as(i64, @intCast(name.len)) + name[0] + p,
            .num => |v| v ^ p,
            .list => |first| 1 + walkChain(first, p),
        };
    }

    fn walkChain(first: ?*const Node, p: i64) i64 {
        var total: i64 = 0;
        var at = first;
        while (at) |n| : (at = n.next) total += n.walk(p);
        return total;
    }
};

const Parser = struct {
    gpa: Allocator,
    text: []const u8,
    pos: usize = 0,
    count: i64 = 0,

    fn skipSpace(parser: *Parser) void {
        while (parser.pos < parser.text.len and parser.text[parser.pos] == ' ') parser.pos += 1;
    }

    fn node(parser: *Parser, prev: ?*Node) !*Node {
        const text = parser.text;
        parser.skipSpace();
        parser.count += 1;
        const n = try parser.gpa.create(Node);
        const c = text[parser.pos];
        if (c == '(') {
            parser.pos += 1;
            var chain: ?*Node = null;
            while (true) {
                parser.skipSpace();
                if (text[parser.pos] == ')') break;
                chain = try parser.node(chain);
            }
            parser.pos += 1;
            n.* = .{ .next = prev, .body = .{ .list = chain } };
            return n;
        }
        const start = parser.pos;
        if (std.ascii.isDigit(c)) {
            var v: i64 = 0;
            while (parser.pos < text.len and std.ascii.isDigit(text[parser.pos])) : (parser.pos += 1) {
                v = v * 10 + (text[parser.pos] - '0');
            }
            n.* = .{ .next = prev, .body = .{ .num = @intCast(v) } };
            return n;
        }
        while (parser.pos < text.len and std.mem.indexOfScalar(u8, " ()", text[parser.pos]) == null) parser.pos += 1;
        n.* = .{ .next = prev, .body = .{ .sym = try parser.gpa.dupe(u8, text[start..parser.pos]) } };
        return n;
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
    for (0..n) |_| seed = try generate(gpa, &text, depth, seed);

    var parser: Parser = .{ .gpa = gpa, .text = text.items };
    var roots: std.ArrayList(*Node) = .empty;
    defer {
        for (roots.items) |root| root.deinit(gpa);
        roots.deinit(gpa);
    }
    while (true) {
        parser.skipSpace();
        if (parser.pos >= text.items.len) break;
        try roots.append(gpa, try parser.node(null));
    }
    var total: i64 = 0;
    for (0..passes) |p| {
        for (roots.items) |root| total += root.walk(@intCast(p));
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n{d}\n{d}\n", .{ text.items.len, parser.count, roots.items.len, total });
    try stdout.interface.flush();
}
