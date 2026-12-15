// Word frequency: count the words of a text, and print the most frequent.

const std = @import("std");

// A byte past ASCII is part of a letter, so only plain ASCII ends a word.
fn inWord(c: u8) bool {
    return c >= 0x80 or std.ascii.isAlphabetic(c);
}

const Entry = struct {
    word: []const u8,
    count: u32,

    // Most frequent first, and in order of the words where as frequent.
    fn lessThan(_: void, a: Entry, b: Entry) bool {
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

    var counts: std.StringHashMap(u32) = .init(gpa);
    defer {
        var words = counts.keyIterator();
        while (words.next()) |word| gpa.free(word.*);
        counts.deinit();
    }
    var lower: std.ArrayList(u8) = .empty;
    defer lower.deinit(gpa);
    var at: usize = 0;
    while (at < text.len) {
        if (!inWord(text[at])) {
            at += 1;
            continue;
        }
        const start = at;
        while (at < text.len and inWord(text[at])) at += 1;
        try lower.resize(gpa, at - start);
        const word = std.ascii.lowerString(lower.items, text[start..at]);
        const entry = try counts.getOrPut(word);
        if (entry.found_existing) {
            entry.value_ptr.* += 1;
        } else {
            entry.key_ptr.* = try gpa.dupe(u8, word);
            entry.value_ptr.* = 1;
        }
    }

    var entries: std.ArrayList(Entry) = .empty;
    defer entries.deinit(gpa);
    var it = counts.iterator();
    while (it.next()) |entry| try entries.append(gpa, .{ .word = entry.key_ptr.*, .count = entry.value_ptr.* });
    std.mem.sort(Entry, entries.items, {}, Entry.lessThan);

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("{d} words\n", .{entries.items.len});
    for (entries.items[0..@min(20, entries.items.len)]) |entry| {
        try out.print("{d}\t{s}\n", .{ entry.count, entry.word });
    }
    try out.flush();
}
