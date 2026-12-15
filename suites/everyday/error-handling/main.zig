// Errors that add up: price orders, and explain each that can't be.

const std = @import("std");
const Writer = std.Io.Writer;

const OrderError = error{ Malformed, NotANumber, OutOfStock, UnknownItem };

// What an error was about: Zig's errors carry no values, so a caller that
// wants the details passes somewhere to leave them.
const Details = struct {
    text: []const u8 = "",

    fn explain(details: Details, out: *Writer, err: OrderError) !void {
        switch (err) {
            error.Malformed => try out.writeAll("not an order"),
            error.NotANumber => try out.print("{s} is not a number", .{details.text}),
            error.OutOfStock => try out.print("not enough of {s}", .{details.text}),
            error.UnknownItem => try out.print("no such item as {s}", .{details.text}),
        }
    }
};

fn inStock(item: []const u8, details: *Details) OrderError!u64 {
    const Item = enum { apple, banana, cherry };
    const known = std.meta.stringToEnum(Item, item) orelse {
        details.text = item;
        return error.UnknownItem;
    };
    return switch (known) {
        .apple => 50,
        .banana => 80,
        .cherry => 100,
    };
}

fn number(text: []const u8, details: *Details) OrderError!u64 {
    return std.fmt.parseInt(u64, text, 10) catch {
        details.text = text;
        return error.NotANumber;
    };
}

fn price(order: []const u8, details: *Details) OrderError!u64 {
    var words = std.mem.splitScalar(u8, order, ' ');
    const item = words.first();
    const quantity_text = words.next() orelse return error.Malformed;
    const each_text = words.next() orelse return error.Malformed;
    if (words.next() != null) return error.Malformed;

    const stock = try inStock(item, details);
    const quantity = try number(quantity_text, details);
    const each = try number(each_text, details);
    if (quantity > stock) {
        details.text = item;
        return error.OutOfStock;
    }
    return quantity * each;
}

fn report(io: std.Io, orders: std.Io.File) !void {
    var in_buffer: [4096]u8 = undefined;
    var reader = orders.reader(io, &in_buffer);
    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(io, &buffer);
    const out = &stdout.interface;

    var total: u64 = 0;
    var at: usize = 0;
    while (try reader.interface.takeDelimiter('\n')) |order| {
        at += 1;
        var details: Details = .{};
        if (price(order, &details)) |cost| {
            total += cost;
        } else |err| {
            try out.print("order {d}: ", .{at});
            try details.explain(out, err);
            try out.writeByte('\n');
        }
    }
    try out.print("total {d}\n", .{total});
    try out.flush();
}

pub fn main(init: std.process.Init) u8 {
    const io = init.io;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const path = args.next() orelse "";
    const orders = std.Io.Dir.cwd().openFile(io, path, .{}) catch {
        std.debug.print("can't open {s}\n", .{path});
        return 1;
    };
    defer orders.close(io);
    report(io, orders) catch {
        std.debug.print("can't read {s}\n", .{path});
        return 1;
    };
    return 0;
}
