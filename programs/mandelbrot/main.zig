// The Computer Language Benchmarks Game
// https://salsa.debian.org/benchmarksgame-team/benchmarksgame/
//
// Zig after the C program contributed by Greg Buchholz.

const std = @import("std");

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "200", 10);
    const w = n;
    const h = n;
    const iter = 50;
    const limit = 2.0;

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("P4\n{d} {d}\n", .{ w, h });

    var bit_num: u4 = 0;
    var byte_acc: u8 = 0;
    for (0..h) |y| {
        for (0..w) |x| {
            var zr: f64 = 0;
            var zi: f64 = 0;
            var tr: f64 = 0;
            var ti: f64 = 0;
            const cr = 2.0 * @as(f64, @floatFromInt(x)) / @as(f64, @floatFromInt(w)) - 1.5;
            const ci = 2.0 * @as(f64, @floatFromInt(y)) / @as(f64, @floatFromInt(h)) - 1.0;

            var i: usize = 0;
            while (i < iter and tr + ti <= limit * limit) : (i += 1) {
                zi = 2.0 * zr * zi + ci;
                zr = tr - ti + cr;
                tr = zr * zr;
                ti = zi * zi;
            }

            byte_acc <<= 1;
            if (tr + ti <= limit * limit) byte_acc |= 0x01;
            bit_num += 1;

            if (bit_num == 8) {
                try out.writeByte(byte_acc);
                byte_acc = 0;
                bit_num = 0;
            } else if (x == w - 1) {
                byte_acc <<= @intCast(8 - w % 8);
                try out.writeByte(byte_acc);
                byte_acc = 0;
                bit_num = 0;
            }
        }
    }
    try out.flush();
}
