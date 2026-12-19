// Group by: one function that groups anything, used on purchases twice.

const std = @import("std");
const Allocator = std.mem.Allocator;

// A map from `K` to `V`: Zig's maps hash strings by their contents only when
// asked to, so a string key takes the string map.
fn Map(comptime K: type, comptime V: type) type {
    return if (K == []const u8) std.StringHashMap(V) else std.AutoHashMap(K, V);
}

// Group `items` by the key `key` gives each, as lists of the items.
fn groupBy(
    comptime T: type,
    comptime K: type,
    gpa: Allocator,
    items: []const T,
    key: fn (*const T) K,
) !Map(K, std.ArrayList(*const T)) {
    var groups: Map(K, std.ArrayList(*const T)) = .init(gpa);
    for (items) |*item| {
        const group = try groups.getOrPut(key(item));
        if (!group.found_existing) group.value_ptr.* = .empty;
        try group.value_ptr.append(gpa, item);
    }
    return groups;
}

fn freeGroups(gpa: Allocator, groups: anytype) void {
    var it = groups.valueIterator();
    while (it.next()) |group| group.deinit(gpa);
    groups.deinit();
}

const Purchase = struct {
    customer: []const u8,
    item: []const u8,
    cents: u64,

    fn parse(gpa: Allocator, line: []const u8) !Purchase {
        var words = std.mem.splitScalar(u8, line, ' ');
        const customer = words.first();
        const item = words.next() orelse return error.Malformed;
        const cents = try std.fmt.parseInt(u64, words.next() orelse return error.Malformed, 10);
        if (words.next() != null) return error.Malformed;
        return .{ .customer = try gpa.dupe(u8, customer), .item = try gpa.dupe(u8, item), .cents = cents };
    }

    fn byCustomer(purchase: *const Purchase) []const u8 {
        return purchase.customer;
    }

    fn byLength(purchase: *const Purchase) usize {
        return purchase.item.len;
    }
};

const Spender = struct {
    customer: []const u8,
    cents: u64,

    // Most spent first, and by name where as much.
    fn lessThan(_: void, a: Spender, b: Spender) bool {
        if (a.cents != b.cents) return a.cents > b.cents;
        return std.mem.lessThan(u8, a.customer, b.customer);
    }
};

const Length = struct {
    length: usize,
    count: usize,

    fn lessThan(_: void, a: Length, b: Length) bool {
        return a.length < b.length;
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var purchases: std.ArrayList(Purchase) = .empty;
    defer {
        for (purchases.items) |purchase| {
            gpa.free(purchase.customer);
            gpa.free(purchase.item);
        }
        purchases.deinit(gpa);
    }
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    while (try stdin.interface.takeDelimiter('\n')) |line| {
        try purchases.append(gpa, try Purchase.parse(gpa, line));
    }

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;

    var by_customer = try groupBy(Purchase, []const u8, gpa, purchases.items, Purchase.byCustomer);
    defer freeGroups(gpa, &by_customer);
    var spending: std.ArrayList(Spender) = .empty;
    defer spending.deinit(gpa);
    var customers = by_customer.iterator();
    while (customers.next()) |group| {
        var cents: u64 = 0;
        for (group.value_ptr.items) |purchase| cents += purchase.cents;
        try spending.append(gpa, .{ .customer = group.key_ptr.*, .cents = cents });
    }
    std.mem.sort(Spender, spending.items, {}, Spender.lessThan);
    for (spending.items[0..@min(3, spending.items.len)]) |spender| {
        try out.print("{s} spent {d}\n", .{ spender.customer, spender.cents });
    }

    var by_length = try groupBy(Purchase, usize, gpa, purchases.items, Purchase.byLength);
    defer freeGroups(gpa, &by_length);
    var lengths: std.ArrayList(Length) = .empty;
    defer lengths.deinit(gpa);
    var groups = by_length.iterator();
    while (groups.next()) |group| {
        try lengths.append(gpa, .{ .length = group.key_ptr.*, .count = group.value_ptr.items.len });
    }
    std.mem.sort(Length, lengths.items, {}, Length.lessThan);
    for (lengths.items) |length| {
        try out.print("{d} items of {d} letters\n", .{ length.count, length.length });
    }
    try out.flush();
}
