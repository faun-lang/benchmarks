// Word frequency: count the words of a text, and print the twenty most frequent.
const std = @import("std");

// A word is a run of letters, and any character past ASCII is one.
fn inWord(c: u8) bool {
    return std.ascii.isAlphabetic(c) or c >= 0x80;
}

const Entry = struct {
    word: []const u8,
    count: u32,

    // The most frequent first, and words as frequent in order.
    fn before(_: void, a: Entry, b: Entry) bool {
        if (a.count != b.count) return a.count > b.count;
        return std.mem.lessThan(u8, a.word, b.word);
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    const text = try stdin.interface.allocRemaining(gpa, .unlimited);
    defer gpa.free(text);
    for (text) |*c| c.* = std.ascii.toLower(c.*);

    // Each word is a slice of the text, so none is copied.
    var counts: std.StringHashMap(u32) = .init(gpa);
    defer counts.deinit();
    var i: usize = 0;
    while (i < text.len) {
        while (i < text.len and !inWord(text[i])) i += 1;
        const start = i;
        while (i < text.len and inWord(text[i])) i += 1;
        if (i > start) {
            const entry = try counts.getOrPutValue(text[start..i], 0);
            entry.value_ptr.* += 1;
        }
    }

    var entries: std.ArrayList(Entry) = .empty;
    defer entries.deinit(gpa);
    var it = counts.iterator();
    while (it.next()) |entry| try entries.append(gpa, .{ .word = entry.key_ptr.*, .count = entry.value_ptr.* });
    std.mem.sortUnstable(Entry, entries.items, {}, Entry.before);

    var out_buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &out_buffer);
    const out = &stdout.interface;
    try out.print("{} words\n", .{entries.items.len});
    for (entries.items[0..@min(20, entries.items.len)]) |entry| {
        try out.print("{}\t{s}\n", .{ entry.count, entry.word });
    }
    try out.flush();
}
