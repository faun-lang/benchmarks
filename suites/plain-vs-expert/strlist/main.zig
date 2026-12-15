// String list: split a text into words that own their bytes, and scan them four times.
// This repo's Zig, after Goose's bench/goose/strlist.goose (Apache-2.0): each
// word is copied into an allocation of its own. Uses ../../../lib/rng/rng.zig.

const std = @import("std");
const rng = @import("rng");

const passes = 4;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);

    var text: std.ArrayList(u8) = .empty;
    defer text.deinit(gpa);
    var r: rng.Stream = .init(12345);
    for (0..n) |_| {
        const length = 3 + r.below(18);
        for (0..length) |_| try text.append(gpa, rng.letter(r.take()));
        try text.append(gpa, ' ');
    }

    var words: std.ArrayList([]u8) = .empty;
    defer {
        for (words.items) |word| gpa.free(word);
        words.deinit(gpa);
    }
    var split = std.mem.tokenizeScalar(u8, text.items, ' ');
    while (split.next()) |word| try words.append(gpa, try gpa.dupe(u8, word));

    var total: i64 = 0;
    for (0..passes) |_| {
        for (words.items) |w| total += @as(i64, @intCast(w.len)) + w[0] + w[w.len - 1];
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n", .{ words.items.len, total });
    try stdout.interface.flush();
}
