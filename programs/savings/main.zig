// Savings: add interest to every account in a hash map, month after month.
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

    var accounts: std.AutoHashMap(u64, u64) = .init(init.gpa);
    defer accounts.deinit();
    for (0..n) |i| try accounts.put(mix(i), 100 * (i % 1000 + 1));

    const deposits = n / 100;
    for (0..120) |month| {
        for (0..deposits) |k| {
            const r = mix(n + month * deposits + k);
            const account = try accounts.getOrPutValue(mix(r % n), 0);
            account.value_ptr.* += (r >> 32) % 10000 + 1;
        }
        var balances = accounts.valueIterator();
        while (balances.next()) |balance| balance.* += balance.* / 1000;
    }

    var total: u64 = 0;
    var checksum: u64 = 0;
    var it = accounts.iterator();
    while (it.next()) |account| {
        total += account.value_ptr.*;
        checksum +%= account.key_ptr.* *% account.value_ptr.*;
    }

    var buffer: [128]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("accounts {}\ntotal {}\nchecksum {}\n", .{ accounts.count(), total, checksum });
    try stdout.interface.flush();
}
