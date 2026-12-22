// Group by: one function that groups anything, used on purchases twice.
const std = @import("std");
const Allocator = std.mem.Allocator;

// Zig's maps hash a string's contents only in a string map.
fn Map(comptime K: type, comptime V: type) type {
    return if (K == []const u8) std.StringHashMap(V) else std.AutoHashMap(K, V);
}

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
    var lists = groups.valueIterator();
    while (lists.next()) |list| list.deinit(gpa);
    groups.deinit();
}

const Purchase = struct {
    customer: []const u8,
    item: []const u8,
    cents: u64,

    fn byCustomer(purchase: *const Purchase) []const u8 {
        return purchase.customer;
    }

    fn byItemLength(purchase: *const Purchase) usize {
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
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    // The names are slices of the input, read whole.
    const input = try stdin.interface.allocRemaining(gpa, .unlimited);
    defer gpa.free(input);
    var purchases: std.ArrayList(Purchase) = .empty;
    defer purchases.deinit(gpa);
    var lines = std.mem.tokenizeScalar(u8, input, '\n');
    while (lines.next()) |line| {
        var words = std.mem.splitScalar(u8, line, ' ');
        const customer = words.first();
        const item = words.next() orelse return error.Malformed;
        const cents = try std.fmt.parseInt(u64, words.next() orelse return error.Malformed, 10);
        try purchases.append(gpa, .{ .customer = customer, .item = item, .cents = cents });
    }

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;

    var by_customer = try groupBy(Purchase, []const u8, gpa, purchases.items, Purchase.byCustomer);
    defer freeGroups(gpa, &by_customer);
    var spenders: std.ArrayList(Spender) = .empty;
    defer spenders.deinit(gpa);
    var customers = by_customer.iterator();
    while (customers.next()) |group| {
        var cents: u64 = 0;
        for (group.value_ptr.items) |purchase| cents += purchase.cents;
        try spenders.append(gpa, .{ .customer = group.key_ptr.*, .cents = cents });
    }
    std.mem.sortUnstable(Spender, spenders.items, {}, Spender.lessThan);
    for (spenders.items[0..@min(3, spenders.items.len)]) |spender| {
        try out.print("{s} spent {}\n", .{ spender.customer, spender.cents });
    }

    var by_item_length = try groupBy(Purchase, usize, gpa, purchases.items, Purchase.byItemLength);
    defer freeGroups(gpa, &by_item_length);
    var lengths: std.ArrayList(Length) = .empty;
    defer lengths.deinit(gpa);
    var groups = by_item_length.iterator();
    while (groups.next()) |group| {
        try lengths.append(gpa, .{ .length = group.key_ptr.*, .count = group.value_ptr.items.len });
    }
    std.mem.sortUnstable(Length, lengths.items, {}, Length.lessThan);
    for (lengths.items) |length| {
        try out.print("{} items of {} letters\n", .{ length.count, length.length });
    }
    try out.flush();
}
