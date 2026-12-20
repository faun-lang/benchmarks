// Iterators: filter and map a long sequence of numbers, and sum what is left.
const std = @import("std");

fn mix(i: u64) u64 {
    var z = i +% 0x9e3779b97f4a7c15;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u64, args.next() orelse return error.Usage, 10);
    var count: u64 = 0;
    var sum: u64 = 0;
    var largest: u64 = 0;
    for (0..10) |round| {
        var kept: u64 = 0;
        for (round * n..round * n + n) |i| {
            const a = mix(i) % 1000;
            if (a % 3 == 0) continue;
            const b = a * a;
            const k = kept;
            kept += 1;
            if (k % 2 != 0) continue;
            const c = b + k;
            count += 1;
            sum +%= c;
            largest = @max(largest, c);
        }
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("count {d}\nsum {d}\nlargest {d}\n", .{ count, sum, largest });
    try stdout.interface.flush();
}
