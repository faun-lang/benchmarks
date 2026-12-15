// The Computer Language Benchmarks Game
// https://salsa.debian.org/benchmarksgame-team/benchmarksgame/
//
// Zig after the straightforward C program by Drake Diedrich: all
// computation, no caching, one thread, a character at a time.

const std = @import("std");
const Writer = std.Io.Writer;

const im = 139968;
const ia = 3877;
const ic = 29573;
var seed: u32 = 42;

fn fastaRand(max: f32) f32 {
    seed = (seed * ia + ic) % im;
    return max * @as(f32, @floatFromInt(seed)) / im;
}

const alu =
    "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG" ++
    "GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA" ++
    "CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT" ++
    "ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA" ++
    "GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG" ++
    "AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC" ++
    "AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

const iub = "acgtBDHKMNRSVWY";
const iub_p = [_]f64{ 0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02 };

const homosapiens = "acgt";
const homosapiens_p = [_]f64{ 0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008 };

const line_len = 60;

fn repeatFasta(out: *Writer, seq: []const u8, n: usize) !void {
    var i: usize = 0;
    while (i < n) : (i += 1) {
        try out.writeByte(seq[i % seq.len]);
        if (i % line_len == line_len - 1) try out.writeByte('\n');
    }
    if (i % line_len != 0) try out.writeByte('\n');
}

fn randomFasta(out: *Writer, symb: []const u8, probability: []const f64, n: usize) !void {
    var i: usize = 0;
    while (i < n) : (i += 1) {
        var v: f64 = fastaRand(1.0);
        var j: usize = 0;
        while (j < symb.len - 1) : (j += 1) {
            v -= probability[j];
            if (v < 0) break;
        }
        try out.writeByte(symb[j]);
        if (i % line_len == line_len - 1) try out.writeByte('\n');
    }
    if (i % line_len != 0) try out.writeByte('\n');
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;

    try out.writeAll(">ONE Homo sapiens alu\n");
    try repeatFasta(out, alu, n * 2);
    try out.writeAll(">TWO IUB ambiguity codes\n");
    try randomFasta(out, iub, &iub_p, n * 3);
    try out.writeAll(">THREE Homo sapiens frequency\n");
    try randomFasta(out, homosapiens, &homosapiens_p, n * 5);
    try out.flush();
}
