// Mandelbrot: draw the Mandelbrot set as a PBM bitmap, eight pixels to a byte.
const std = @import("std");

fn inSet(cr: f64, ci: f64) bool {
    var zr: f64 = 0;
    var zi: f64 = 0;
    var tr: f64 = 0;
    var ti: f64 = 0;
    var i: usize = 0;
    while (i < 50 and tr + ti <= 4) : (i += 1) {
        zi = 2 * zr * zi + ci;
        zr = tr - ti + cr;
        tr = zr * zr;
        ti = zi * zi;
    }
    return tr + ti <= 4;
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "200", 10);
    const size: f64 = @floatFromInt(n);

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("P4\n{} {}\n", .{ n, n });
    for (0..n) |y| {
        const ci = 2 * @as(f64, @floatFromInt(y)) / size - 1;
        var x: usize = 0;
        while (x < n) : (x += 8) {
            var byte: u8 = 0;
            for (x..x + 8) |bit| {
                const set = bit < n and inSet(2 * @as(f64, @floatFromInt(bit)) / size - 1.5, ci);
                byte = byte << 1 | @intFromBool(set);
            }
            try out.writeByte(byte);
        }
    }
    try out.flush();
}
