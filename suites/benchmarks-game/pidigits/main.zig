// The Computer Language Benchmarks Game
// https://salsa.debian.org/benchmarksgame-team/benchmarksgame/
//
// Zig after the Go program by The Go Authors, Sean Lake and Bert Gijsbers,
// based on pidigits.c by Paolo Bonzini, Sean Bartlett and Michael Mellor.

const std = @import("std");
const Int = std.math.big.int.Managed;

const Pi = struct {
    tmp1: Int,
    tmp2: Int,
    rem: Int,
    y2: Int,
    bigk: Int,
    accum: Int,
    denom: Int,
    numer: Int,
    ten: Int,
    three: Int,
    four: Int,

    fn init(gpa: std.mem.Allocator) !Pi {
        return .{
            .tmp1 = try Int.initSet(gpa, 0),
            .tmp2 = try Int.initSet(gpa, 0),
            .rem = try Int.initSet(gpa, 0),
            .y2 = try Int.initSet(gpa, 1),
            .bigk = try Int.initSet(gpa, 0),
            .accum = try Int.initSet(gpa, 0),
            .denom = try Int.initSet(gpa, 1),
            .numer = try Int.initSet(gpa, 1),
            .ten = try Int.initSet(gpa, 10),
            .three = try Int.initSet(gpa, 3),
            .four = try Int.initSet(gpa, 4),
        };
    }

    fn deinit(pi: *Pi) void {
        inline for (std.meta.fields(Pi)) |field| @field(pi, field.name).deinit();
    }

    fn nextTerm(pi: *Pi, start: u64) !u64 {
        var k = start;
        while (true) {
            k += 1;
            try pi.y2.set(k * 2 + 1);
            try pi.bigk.set(k);

            try pi.tmp1.shiftLeft(&pi.numer, 1);
            try pi.accum.add(&pi.accum, &pi.tmp1);
            try pi.accum.mul(&pi.accum, &pi.y2);
            try pi.denom.mul(&pi.denom, &pi.y2);
            try pi.numer.mul(&pi.numer, &pi.bigk);

            if (pi.accum.order(pi.numer) == .gt) return k;
        }
    }

    fn extractDigit(pi: *Pi, nth: *const Int) !u8 {
        try pi.tmp1.mul(nth, &pi.numer);
        try pi.tmp2.add(&pi.tmp1, &pi.accum);
        try pi.tmp1.divFloor(&pi.rem, &pi.tmp2, &pi.denom);
        return pi.tmp1.toInt(u8);
    }

    fn nextDigit(pi: *Pi, k: *u64) !u8 {
        while (true) {
            k.* = try pi.nextTerm(k.*);
            const d3 = try pi.extractDigit(&pi.three);
            const d4 = try pi.extractDigit(&pi.four);
            if (d3 == d4) return d3;
        }
    }

    fn eliminateDigit(pi: *Pi, d: u8) !void {
        try pi.tmp1.set(d);
        try pi.tmp1.mul(&pi.denom, &pi.tmp1);
        try pi.accum.sub(&pi.accum, &pi.tmp1);
        try pi.accum.mul(&pi.accum, &pi.ten);
        try pi.numer.mul(&pi.numer, &pi.ten);
    }
};

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "27", 10);

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;

    var pi = try Pi.init(init.gpa);
    defer pi.deinit();
    var line: [10]u8 = undefined;
    var len: usize = 0;
    var k: u64 = 0;
    for (1..n + 1) |i| {
        const d = try pi.nextDigit(&k);
        line[len] = '0' + d;
        len += 1;
        if (len == line.len) {
            try out.print("{s}\t:{d}\n", .{ line[0..len], i });
            len = 0;
        }
        try pi.eliminateDigit(d);
    }
    if (len > 0) try out.print("{s:<10}\t:{d}\n", .{ line[0..len], n });
    try out.flush();
}
