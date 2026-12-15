// Shopping cart: change a cart, save it, and go back to what was saved.

const std = @import("std");
const Allocator = std.mem.Allocator;

const Item = struct {
    name: []const u8,
    quantity: u64,
};

// A cart owns its items' names, so a saved copy has names of its own.
const Cart = struct {
    items: std.ArrayList(Item) = .empty,

    fn deinit(cart: *Cart, gpa: Allocator) void {
        for (cart.items.items) |item| gpa.free(item.name);
        cart.items.deinit(gpa);
    }

    fn clone(cart: Cart, gpa: Allocator) !Cart {
        const copy: Cart = .{ .items = try cart.items.clone(gpa) };
        for (copy.items.items) |*item| item.name = try gpa.dupe(u8, item.name);
        return copy;
    }

    fn add(cart: *Cart, gpa: Allocator, name: []const u8, quantity: u64) !void {
        for (cart.items.items) |*item| {
            if (std.mem.eql(u8, item.name, name)) {
                item.quantity += quantity;
                return;
            }
        }
        try cart.items.append(gpa, .{ .name = try gpa.dupe(u8, name), .quantity = quantity });
    }

    fn remove(cart: *Cart, gpa: Allocator, name: []const u8) void {
        for (cart.items.items, 0..) |item, i| {
            if (std.mem.eql(u8, item.name, name)) {
                gpa.free(item.name);
                _ = cart.items.orderedRemove(i);
                return;
            }
        }
    }

    pub fn format(cart: Cart, w: *std.Io.Writer) std.Io.Writer.Error!void {
        if (cart.items.items.len == 0) return w.writeAll("nothing");
        for (cart.items.items, 0..) |item, i| {
            if (i > 0) try w.writeAll(", ");
            try w.print("{s} {d}", .{ item.name, item.quantity });
        }
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var cart: Cart = .{};
    defer cart.deinit(gpa);
    var saved: std.ArrayList(Cart) = .empty;
    defer {
        for (saved.items) |*copy| copy.deinit(gpa);
        saved.deinit(gpa);
    }

    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    while (try stdin.interface.takeDelimiter('\n')) |line| {
        var words = std.mem.splitScalar(u8, line, ' ');
        const Command = enum { add, remove, save, undo };
        switch (std.meta.stringToEnum(Command, words.first()) orelse continue) {
            .add => {
                const name = words.next() orelse continue;
                const quantity = std.fmt.parseInt(u64, words.next() orelse continue, 10) catch 0;
                try cart.add(gpa, name, quantity);
            },
            .remove => cart.remove(gpa, words.next() orelse continue),
            .save => try saved.append(gpa, try cart.clone(gpa)),
            .undo => if (saved.pop()) |last| {
                cart.deinit(gpa);
                cart = last;
            },
        }
    }

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("in the cart: {f}\n", .{cart});
    try out.print("last saved: {f}\n", .{if (saved.items.len > 0) saved.items[saved.items.len - 1] else Cart{}});
    try out.flush();
}
