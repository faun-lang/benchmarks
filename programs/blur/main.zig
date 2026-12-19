// Blur: soften a square image of bytes 64 times, each pixel with the eight around it.
const std = @import("std");

fn blur(n: usize, from: []const u8, to: []u8) void {
    for (1..n - 1) |y| {
        for (1..n - 1) |x| {
            const i = y * n + x;
            const sum = @as(u32, from[i - n - 1]) + 2 * @as(u32, from[i - n]) + @as(u32, from[i - n + 1]) +
                2 * @as(u32, from[i - 1]) + 4 * @as(u32, from[i]) + 2 * @as(u32, from[i + 1]) +
                @as(u32, from[i + n - 1]) + 2 * @as(u32, from[i + n]) + @as(u32, from[i + n + 1]);
            to[i] = @intCast(sum / 16);
        }
    }
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1024", 10);

    const a = try init.gpa.alloc(u8, n * n);
    defer init.gpa.free(a);
    const b = try init.gpa.alloc(u8, n * n);
    defer init.gpa.free(b);
    @memset(b, 0);
    var random: u64 = 12345;
    for (a) |*pixel| {
        random ^= random << 13;
        random ^= random >> 7;
        random ^= random << 17;
        pixel.* = @intCast(random % 256);
    }
    for (0..32) |_| {
        blur(n, a, b);
        blur(n, b, a);
    }
    var total: u64 = 0;
    for (a) |pixel| total += pixel;

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{}\n", .{total});
    try stdout.interface.flush();
}
