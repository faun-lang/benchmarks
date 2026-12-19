// Respond: for each of N requests build a response, a name and a list of
// items that each own a string, and write it as JSON into a new buffer.
// This repo's Zig, after Goose's bench/goose/respond.goose (Apache-2.0): the
// name, the item list and each sku are allocations of their own, freed with
// the rendered text before the next request.

const std = @import("std");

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

const Item = struct {
    sku: []u8,
    qty: u64,
    price: u64,
};

const Resp = struct {
    id: u64,
    user: []u8,
    items: []Item,

    fn deinit(resp: Resp, gpa: std.mem.Allocator) void {
        for (resp.items) |item| gpa.free(item.sku);
        gpa.free(resp.items);
        gpa.free(resp.user);
    }
};

fn nameOf(gpa: std.mem.Allocator, seed: u64) ![]u8 {
    var r = next(seed);
    const n = 3 + r % 8;
    const odd = (r >> 8) % 8 == 0;
    const s = try gpa.alloc(u8, n);
    for (s, 0..) |*c, i| {
        r = next(r);
        if (odd and i == 1) {
            c.* = if (r % 2 == 0) '"' else '\\';
        } else {
            c.* = letter(r);
        }
    }
    return s;
}

fn skuOf(gpa: std.mem.Allocator, seed: u64) ![]u8 {
    const s = try gpa.alloc(u8, 6);
    var r = next(seed);
    s[0] = 'A' + @as(u8, @intCast(r % 26));
    s[1] = 'A' + @as(u8, @intCast((r >> 8) % 26));
    for (s[2..]) |*c| {
        r = next(r);
        c.* = '0' + @as(u8, @intCast(r % 10));
    }
    return s;
}

fn makeItems(gpa: std.mem.Allocator, seed: u64, n: u64) ![]Item {
    const items = try gpa.alloc(Item, n);
    var made: usize = 0;
    errdefer {
        for (items[0..made]) |item| gpa.free(item.sku);
        gpa.free(items);
    }
    var r = seed;
    for (items) |*item| {
        r = next(r);
        item.* = .{
            .sku = try skuOf(gpa, r),
            .qty = 1 + (r >> 8) % 5,
            .price = 100 + (r >> 16) % 99900,
        };
        made += 1;
    }
    return items;
}

fn emitStr(out: *std.Io.Writer, s: []const u8) !void {
    try out.writeByte('"');
    for (s) |c| {
        if (c == '"' or c == '\\') try out.writeByte('\\');
        try out.writeByte(c);
    }
    try out.writeByte('"');
}

fn render(gpa: std.mem.Allocator, resp: Resp) ![]u8 {
    var buf: std.Io.Writer.Allocating = .init(gpa);
    errdefer buf.deinit();
    const out = &buf.writer;
    try out.print("{{\"id\":{d}", .{resp.id});
    try out.writeAll(",\"user\":");
    try emitStr(out, resp.user);
    try out.writeAll(",\"items\":[");
    var total: u64 = 0;
    for (resp.items, 0..) |item, i| {
        if (i > 0) try out.writeByte(',');
        try out.writeAll("{\"sku\":");
        try emitStr(out, item.sku);
        try out.print(",\"qty\":{d},\"price\":{d}}}", .{ item.qty, item.price });
        total += item.qty * item.price;
    }
    try out.print("],\"total\":{d}}}", .{total});
    return buf.toOwnedSlice();
}

fn fnv(s: []const u8) u64 {
    var h: u64 = 0xcbf29ce484222325;
    for (s) |c| h = (h ^ c) *% 0x100000001b3;
    return h;
}

const Handled = struct { hash: u64, len: usize };

fn handle(gpa: std.mem.Allocator, seed: u64) !Handled {
    const r = next(seed);
    const n = 1 + r % 8;
    const user = try nameOf(gpa, r >> 8);
    errdefer gpa.free(user);
    const resp: Resp = .{
        .id = (r >> 4) % 1000000,
        .user = user,
        .items = try makeItems(gpa, r >> 16, n),
    };
    defer resp.deinit(gpa);
    const out = try render(gpa, resp);
    defer gpa.free(out);
    return .{ .hash = fnv(out), .len = out.len };
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u64, args.next() orelse return error.Usage, 10);

    var seed: u64 = 12345;
    var h: u64 = 0;
    var bytes: usize = 0;
    for (0..n) |i| {
        seed = next(seed);
        const handled = try handle(gpa, seed);
        h ^= handled.hash *% 31 +% i;
        bytes += handled.len;
    }

    var buf: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    try out.print("{d}\n{d}\n{d}\n", .{ n, bytes, h });
    try out.flush();
}
