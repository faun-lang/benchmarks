// FFT: transform 262,144 complex numbers by a radix-2 fast Fourier transform, again and again.
const std = @import("std");
const Complex = std.math.Complex(f64);

const n = 262144;

fn fft(x: []Complex) void {
    var j: usize = 0;
    for (1..x.len) |i| {
        var bit = x.len >> 1;
        while (j & bit != 0) : (bit >>= 1) j ^= bit;
        j ^= bit;
        if (i < j) std.mem.swap(Complex, &x[i], &x[j]);
    }
    var len: usize = 2;
    while (len <= x.len) : (len <<= 1) {
        const angle = -2 * std.math.pi / @as(f64, @floatFromInt(len));
        const turn = Complex.init(@cos(angle), @sin(angle));
        var start: usize = 0;
        while (start < x.len) : (start += len) {
            var w = Complex.init(1, 0);
            for (start..start + len / 2) |k| {
                const u = x[k];
                const v = x[k + len / 2].mul(w);
                x[k] = u.add(v);
                x[k + len / 2] = u.sub(v);
                w = w.mul(turn);
            }
        }
    }
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const passes = try std.fmt.parseInt(usize, args.next() orelse "12", 10);

    const x = try init.gpa.alloc(Complex, n);
    defer init.gpa.free(x);
    var sum = Complex.init(0, 0);
    for (0..passes) |pass| {
        for (x, 0..) |*c, i| {
            const re: f64 = @floatFromInt((i * 73 + pass * 31 + 19) & 1023);
            const im: f64 = @floatFromInt((i * 19 + pass * 97 + 7) & 1023);
            c.* = Complex.init((re - 512) / 512, (im - 512) / 1024);
        }
        fft(x);
        var i: usize = 0;
        while (i < n) : (i += 17) sum = sum.add(x[i]);
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d:.6} {d:.6}\n", .{ sum.re, sum.im });
    try stdout.interface.flush();
}
