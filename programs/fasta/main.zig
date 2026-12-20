// Fasta: write a repeated DNA sequence and two random ones, sixty bases to a line.
const std = @import("std");
const Writer = std.Io.Writer;

const alu = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGGGAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGACCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAATACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCAGCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGGAGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCCAGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

const Weight = struct { base: u8, probability: f64 };

const iub = [_]Weight{
    .{ .base = 'a', .probability = 0.27 }, .{ .base = 'c', .probability = 0.12 },
    .{ .base = 'g', .probability = 0.12 }, .{ .base = 't', .probability = 0.27 },
    .{ .base = 'B', .probability = 0.02 }, .{ .base = 'D', .probability = 0.02 },
    .{ .base = 'H', .probability = 0.02 }, .{ .base = 'K', .probability = 0.02 },
    .{ .base = 'M', .probability = 0.02 }, .{ .base = 'N', .probability = 0.02 },
    .{ .base = 'R', .probability = 0.02 }, .{ .base = 'S', .probability = 0.02 },
    .{ .base = 'V', .probability = 0.02 }, .{ .base = 'W', .probability = 0.02 },
    .{ .base = 'Y', .probability = 0.02 },
};

const homo_sapiens = [_]Weight{
    .{ .base = 'a', .probability = 0.3029549426680 }, .{ .base = 'c', .probability = 0.1979883004921 },
    .{ .base = 'g', .probability = 0.1975473066391 }, .{ .base = 't', .probability = 0.3015094502008 },
};

var seed: u32 = 42;

fn randomFraction() f64 {
    seed = (seed * 3877 + 29573) % 139968;
    return @as(f64, @floatFromInt(seed)) / 139968;
}

fn pick(table: []const Weight, start: f64) u8 {
    var fraction = start;
    for (table) |weight| {
        fraction -= weight.probability;
        if (fraction < 0) return weight.base;
    }
    return table[table.len - 1].base;
}

fn repeat(out: *Writer, sequence: []const u8, n: usize) !void {
    for (0..n) |i| {
        try out.writeByte(sequence[i % sequence.len]);
        if (i % 60 == 59) try out.writeByte('\n');
    }
    if (n % 60 != 0) try out.writeByte('\n');
}

fn randomBases(out: *Writer, table: []const Weight, n: usize) !void {
    for (0..n) |i| {
        try out.writeByte(pick(table, randomFraction()));
        if (i % 60 == 59) try out.writeByte('\n');
    }
    if (n % 60 != 0) try out.writeByte('\n');
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.writeAll(">ONE Homo sapiens alu\n");
    try repeat(out, alu, 2 * n);
    try out.writeAll(">TWO IUB ambiguity codes\n");
    try randomBases(out, &iub, 3 * n);
    try out.writeAll(">THREE Homo sapiens frequency\n");
    try randomBases(out, &homo_sapiens, 5 * n);
    try out.flush();
}
