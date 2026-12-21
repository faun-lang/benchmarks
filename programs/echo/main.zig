// Echo: mix a byte signal with a delayed copy of itself 64 times.
const std = @import("std");

fn echo(signal: []const u8, output: []u8) void {
    for (signal, 0..) |sample, i| {
        output[i] = if (i < 4096) sample else @intCast((@as(u16, sample) + signal[i - 4096]) / 2);
    }
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1048576", 10);
    const a = try init.gpa.alloc(u8, n);
    defer init.gpa.free(a);
    const b = try init.gpa.alloc(u8, n);
    defer init.gpa.free(b);
    var state: u64 = 12345;
    for (a) |*sample| {
        state ^= state << 13;
        state ^= state >> 7;
        state ^= state << 17;
        sample.* = @truncate(state);
    }
    for (0..32) |_| {
        echo(a, b);
        echo(b, a);
    }
    var total: u64 = 0;
    for (a) |sample| total += sample;
    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{}\n", .{total});
    try stdout.interface.flush();
}
