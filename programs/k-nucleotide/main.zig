// The Computer Language Benchmarks Game
// https://salsa.debian.org/benchmarksgame-team/benchmarksgame/
//
// Zig after the C program contributed by Jeremy Zerfas: each run of bases
// is packed into a 64-bit key, two bits a base, and counted in a hash map.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Writer = std.Io.Writer;

const Counts = std.AutoHashMap(u64, u32);

fn code(nucleotide: u8) u8 {
    return switch (nucleotide) {
        'A', 'a' => 0,
        'C', 'c' => 1,
        'G', 'g' => 2,
        else => 3,
    };
}

// Count every run of `length` bases in `sequence`.
fn count(gpa: Allocator, sequence: []const u8, length: usize) !Counts {
    var counts: Counts = .init(gpa);
    const mask = (@as(u64, 1) << @intCast(2 * length)) - 1;
    var key: u64 = 0;
    for (sequence[0 .. length - 1]) |c| key = (key << 2 & mask) | c;
    for (sequence[length - 1 ..]) |c| {
        key = (key << 2 & mask) | c;
        const entry = try counts.getOrPut(key);
        if (entry.found_existing) entry.value_ptr.* += 1 else entry.value_ptr.* = 1;
    }
    return counts;
}

fn decode(key: u64, length: usize, buffer: []u8) []const u8 {
    var rest = key;
    var i = length;
    while (i > 0) {
        i -= 1;
        buffer[i] = "ACGT"[@intCast(rest & 3)];
        rest >>= 2;
    }
    return buffer[0..length];
}

const Entry = struct {
    key: u64,
    value: u32,

    // More frequent first, and in order of their bases where as frequent.
    fn lessThan(_: void, a: Entry, b: Entry) bool {
        if (a.value != b.value) return a.value > b.value;
        return a.key < b.key;
    }
};

fn writeFrequencies(gpa: Allocator, out: *Writer, sequence: []const u8, length: usize) !void {
    var counts = try count(gpa, sequence, length);
    defer counts.deinit();

    var entries: std.ArrayList(Entry) = .empty;
    defer entries.deinit(gpa);
    var it = counts.iterator();
    while (it.next()) |entry| try entries.append(gpa, .{ .key = entry.key_ptr.*, .value = entry.value_ptr.* });
    std.mem.sort(Entry, entries.items, {}, Entry.lessThan);

    const total: f64 = @floatFromInt(sequence.len - length + 1);
    var buffer: [32]u8 = undefined;
    for (entries.items) |entry| {
        const frequency = 100.0 * @as(f64, @floatFromInt(entry.value)) / total;
        try out.print("{s} {d:.3}\n", .{ decode(entry.key, length, &buffer), frequency });
    }
    try out.writeByte('\n');
}

fn writeCount(gpa: Allocator, out: *Writer, sequence: []const u8, oligonucleotide: []const u8) !void {
    var counts = try count(gpa, sequence, oligonucleotide.len);
    defer counts.deinit();

    var key: u64 = 0;
    for (oligonucleotide) |c| key = (key << 2) | code(c);
    try out.print("{d}\t{s}\n", .{ counts.get(key) orelse 0, oligonucleotide });
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    const in = &stdin.interface;

    // Find the start of the third sequence, then read and encode it.
    while (try in.takeDelimiter('\n')) |line| {
        if (std.mem.startsWith(u8, line, ">THREE")) break;
    }
    var sequence: std.ArrayList(u8) = .empty;
    defer sequence.deinit(gpa);
    while (try in.takeDelimiter('\n')) |line| {
        if (line.len > 0 and line[0] == '>') break;
        for (line) |c| try sequence.append(gpa, code(c));
    }

    var out_buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &out_buffer);
    const out = &stdout.interface;

    try writeFrequencies(gpa, out, sequence.items, 1);
    try writeFrequencies(gpa, out, sequence.items, 2);
    for ([_][]const u8{ "GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT" }) |oligonucleotide| {
        try writeCount(gpa, out, sequence.items, oligonucleotide);
    }
    try out.flush();
}
