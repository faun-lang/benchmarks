// Respond: build a response to each request, write it out as JSON, and drop both.
const std = @import("std");

const name_chars = "abcdefghijklmnopqrstuvwxyz\"\\";
const sku_chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";

const Item = struct {
    sku: []u8,
    quantity: u64,
    price: u64,
};

const Response = struct {
    id: u64,
    user: []u8,
    items: []Item,

    fn deinit(r: Response, gpa: std.mem.Allocator) void {
        for (r.items) |item| gpa.free(item.sku);
        gpa.free(r.items);
        gpa.free(r.user);
    }

    fn toJson(r: Response, gpa: std.mem.Allocator) ![]u8 {
        var out: std.ArrayList(u8) = .empty;
        try out.print(gpa, "{{\"id\":{},\"user\":", .{r.id});
        try appendQuoted(&out, gpa, r.user);
        try out.appendSlice(gpa, ",\"items\":[");
        var total: u64 = 0;
        for (r.items, 0..) |item, i| {
            if (i > 0) try out.append(gpa, ',');
            try out.appendSlice(gpa, "{\"sku\":");
            try appendQuoted(&out, gpa, item.sku);
            try out.print(gpa, ",\"qty\":{},\"price\":{}}}", .{ item.quantity, item.price });
            total += item.quantity * item.price;
        }
        try out.print(gpa, "],\"total\":{}}}", .{total});
        return out.toOwnedSlice(gpa);
    }
};

fn appendQuoted(out: *std.ArrayList(u8), gpa: std.mem.Allocator, text: []const u8) !void {
    try out.append(gpa, '"');
    for (text) |c| {
        if (c == '"' or c == '\\') try out.append(gpa, '\\');
        try out.append(gpa, c);
    }
    try out.append(gpa, '"');
}

// SplitMix64.
const Random = struct {
    state: u64 = 0,

    fn next(r: *Random) u64 {
        r.state +%= 0x9e3779b97f4a7c15;
        var z = r.state;
        z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
        z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
        return z ^ (z >> 31);
    }

    fn below(r: *Random, n: u64) u64 {
        return r.next() % n;
    }

    fn text(r: *Random, gpa: std.mem.Allocator, chars: []const u8, length: u64) ![]u8 {
        const out = try gpa.alloc(u8, length);
        for (out) |*c| c.* = chars[r.below(chars.len)];
        return out;
    }

    fn request(r: *Random, gpa: std.mem.Allocator) !Response {
        const id = r.below(1000000);
        const user = try r.text(gpa, name_chars, 3 + r.below(8));
        const items = try gpa.alloc(Item, 1 + r.below(8));
        for (items) |*item| {
            const sku = try r.text(gpa, sku_chars, 4 + r.below(5));
            const quantity = 1 + r.below(5);
            item.* = .{ .sku = sku, .quantity = quantity, .price = 100 + r.below(99900) };
        }
        return .{ .id = id, .user = user, .items = items };
    }
};

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const requests = try std.fmt.parseInt(u64, args.next() orelse "1000", 10);

    var random: Random = .{};
    var bytes: u64 = 0;
    var hash: u64 = 0xcbf29ce484222325;
    for (0..requests) |_| {
        const response = try random.request(init.gpa);
        defer response.deinit(init.gpa);
        const json = try response.toJson(init.gpa);
        defer init.gpa.free(json);
        bytes += json.len;
        // FNV-1a.
        for (json) |c| hash = (hash ^ c) *% 0x100000001b3;
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{}\n{}\n", .{ bytes, hash });
    try stdout.interface.flush();
}
