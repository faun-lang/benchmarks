// K-nucleotide: count every run of k bases of a DNA sequence in a hash map.
const std = @import("std");
const Allocator = std.mem.Allocator;
const Writer = std.Io.Writer;

const Counts = std.AutoHashMap(u64, u32);

fn code(base: u8) u64 {
    return switch (base) {
        'A', 'a' => 0,
        'C', 'c' => 1,
        'G', 'g' => 2,
        else => 3,
    };
}

// Each run of k bases is keyed by its bases, two bits each.
fn count(gpa: Allocator, sequence: []const u64, k: usize) !Counts {
    var counts: Counts = .init(gpa);
    const mask = (@as(u64, 1) << @intCast(2 * k)) - 1;
    var key: u64 = 0;
    for (sequence, 0..) |base, i| {
        key = (key << 2 | base) & mask;
        if (i + 1 >= k) {
            const entry = try counts.getOrPutValue(key, 0);
            entry.value_ptr.* += 1;
        }
    }
    return counts;
}

const Entry = struct {
    key: u64,
    count: u32,

    // The most frequent first, and those as frequent in order of their bases.
    fn lessThan(_: void, a: Entry, b: Entry) bool {
        if (a.count != b.count) return a.count > b.count;
        return a.key < b.key;
    }
};

fn printFrequencies(gpa: Allocator, out: *Writer, sequence: []const u64, k: usize) !void {
    var counts = try count(gpa, sequence, k);
    defer counts.deinit();
    var entries: std.ArrayList(Entry) = .empty;
    defer entries.deinit(gpa);
    var it = counts.iterator();
    while (it.next()) |entry| try entries.append(gpa, .{ .key = entry.key_ptr.*, .count = entry.value_ptr.* });
    std.mem.sortUnstable(Entry, entries.items, {}, Entry.lessThan);

    const total: f64 = @floatFromInt(sequence.len - k + 1);
    for (entries.items) |entry| {
        for (0..k) |j| try out.writeByte("ACGT"[@intCast(entry.key >> @intCast(2 * (k - 1 - j)) & 3)]);
        try out.print(" {d:.3}\n", .{100 * @as(f64, @floatFromInt(entry.count)) / total});
    }
    try out.writeByte('\n');
}

fn printCount(gpa: Allocator, out: *Writer, sequence: []const u64, run: []const u8) !void {
    var counts = try count(gpa, sequence, run.len);
    defer counts.deinit();
    var key: u64 = 0;
    for (run) |base| key = key << 2 | code(base);
    try out.print("{}\t{s}\n", .{ counts.get(key) orelse 0, run });
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    const in = &stdin.interface;

    while (try in.takeDelimiter('\n')) |line| {
        if (std.mem.startsWith(u8, line, ">THREE")) break;
    }
    var sequence: std.ArrayList(u64) = .empty;
    defer sequence.deinit(gpa);
    while (try in.takeDelimiter('\n')) |line| {
        if (std.mem.startsWith(u8, line, ">")) break;
        for (line) |base| try sequence.append(gpa, code(base));
    }

    var out_buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &out_buffer);
    const out = &stdout.interface;
    try printFrequencies(gpa, out, sequence.items, 1);
    try printFrequencies(gpa, out, sequence.items, 2);
    for ([_][]const u8{ "GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT" }) |run| {
        try printCount(gpa, out, sequence.items, run);
    }
    try out.flush();
}
