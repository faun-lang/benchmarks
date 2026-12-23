// Varint: write signed numbers as ZigZag varints and read them back.
const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    var bytes: std.ArrayList(u8) = .empty;
    defer bytes.deinit(gpa);
    var state: i64 = 1;
    for (0..n) |_| {
        state = @mod(state * 48271, 2147483647);
        const width = @as(i64, 1) << @intCast(1 + @mod(state, 31));
        const x = @mod(state, width) - @divExact(width, 2);
        var value = if (x >= 0) 2 * x else -2 * x - 1;
        while (value >= 128) : (value >>= 7) {
            try bytes.append(gpa, @intCast((value & 127) | 128));
        }
        try bytes.append(gpa, @intCast(value));
    }

    var total: i64 = 0;
    var byte_sum: i64 = 0;
    var value: i64 = 0;
    var shift: u6 = 0;
    for (bytes.items) |byte| {
        byte_sum += byte;
        value |= @as(i64, byte & 127) << shift;
        if (byte < 128) {
            const half = @divTrunc(value, 2);
            total += if (value & 1 == 0) half else -half - 1;
            shift = 0;
            value = 0;
        } else {
            shift += 7;
        }
    }
    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d} {d} {d}\n", .{ bytes.items.len, byte_sum, total });
    try stdout.interface.flush();
}
