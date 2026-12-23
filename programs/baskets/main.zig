// Baskets: add up each small order by product in a hash map of its own, and price it.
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
    const n = try std.fmt.parseInt(u64, args.next() orelse "1000", 10);

    var products: u64 = 0;
    var free: u64 = 0;
    var total: u64 = 0;
    for (0..n) |order| {
        var basket: std.AutoHashMap(u64, u64) = .init(init.gpa);
        defer basket.deinit();
        const lines = mix(9 * order) % 8 + 1;
        for (1..lines + 1) |line| {
            const r = mix(9 * order + line);
            const item = try basket.getOrPutValue(r % 30, 0);
            item.value_ptr.* += (r >> 32) % 3 + 1;
        }
        products += basket.count();
        var items = basket.iterator();
        while (items.next()) |item| {
            const quantity = item.value_ptr.*;
            free += quantity / 3;
            total += (quantity - quantity / 3) * (99 + 50 * item.key_ptr.*);
        }
    }

    var buffer: [128]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("products {}\nfree {}\ntotal {}\n", .{ products, free, total });
    try stdout.interface.flush();
}
