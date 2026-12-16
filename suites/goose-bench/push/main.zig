// Push: push records onto a list, keeping the place of every 64th.
// This repo's Zig, after Goose's bench/goose/push.goose (Apache-2.0). A
// growing list moves its records, so the places kept are indices. Uses
// ../../../lib/rng/rng.zig.

const std = @import("std");
const rng = @import("rng");

const Item = struct {
    key: i32,
    val: i32,
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);

    var items: std.ArrayList(Item) = .empty;
    defer items.deinit(gpa);
    var marks: std.ArrayList(usize) = .empty;
    defer marks.deinit(gpa);
    var r: rng.Stream = .init(12345);
    for (0..n) |i| {
        try items.append(gpa, .{ .key = @intCast(r.below(1000000)), .val = @intCast(i % 97) });
        if (i % 64 == 0) try marks.append(gpa, items.items.len - 1);
    }

    var total: i64 = 0;
    for (items.items) |item| total += item.key;
    var marked: i64 = 0;
    for (marks.items) |m| marked += items.items[m].val;

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n{d}\n{d}\n", .{ items.items.len, marks.items.len, total, marked });
    try stdout.interface.flush();
}
