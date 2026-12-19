// Blur: soften a square image of bytes sixteen times, each pixel with the
// eight around it, working out each pixel's index.
// This repo's Zig, after Goose's bench/goose/blur.goose (Apache-2.0): slices
// are bounds-checked in ReleaseSafe only, so this ReleaseFast build checks
// none.

const std = @import("std");

/// The xorshift64 state after `x`.
fn next(x: u64) u64 {
    var v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    return v;
}

const passes = 16;

fn blur(src: []const u8, dst: []u8, w: usize) void {
    for (1..w - 1) |y| {
        for (1..w - 1) |x| {
            const i = y * w + x;
            const s = @as(u16, src[i - w - 1]) +
                @as(u16, src[i - w]) * 2 +
                @as(u16, src[i - w + 1]) +
                @as(u16, src[i - 1]) * 2 +
                @as(u16, src[i]) * 4 +
                @as(u16, src[i + 1]) * 2 +
                @as(u16, src[i + w - 1]) +
                @as(u16, src[i + w]) * 2 +
                @as(u16, src[i + w + 1]);
            dst[i] = @intCast(s >> 4);
        }
    }
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const w = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);

    const a = try gpa.alloc(u8, w * w);
    defer gpa.free(a);
    // Border pixels are never written, so b's border stays zero throughout.
    const b = try gpa.alloc(u8, w * w);
    defer gpa.free(b);
    @memset(b, 0);
    var r: u64 = 12345;
    for (a) |*v| {
        r = next(r);
        v.* = @intCast(r % 256);
    }
    for (0..passes / 2) |_| {
        blur(a, b, w);
        blur(b, a, w);
    }
    var total: u64 = 0;
    for (a) |v| total += v;

    var buf: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    try out.print("{d}\n{d}\n", .{ w, total });
    try out.flush();
}
