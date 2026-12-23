// Reconcile: settle invoices in a hash map against payments, and add up what is still owed.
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

    var unpaid: std.AutoHashMap(u64, u64) = .init(init.gpa);
    defer unpaid.deinit();
    for (0..n) |i| try unpaid.put(mix(i), i % 1000 + 1);

    var sent = n;
    var settled: u64 = 0;
    var mistaken: u64 = 0;
    for (0..4 * n) |j| {
        if (j % 2 == 0) {
            try unpaid.put(mix(sent), sent % 1000 + 1);
            sent += 1;
        }
        const r = mix(4 * n + j);
        const number = mix(r % sent);
        const paid = (r >> 32) % 1000 + 1;
        if (unpaid.getPtr(number)) |owed| {
            if (owed.* > paid) {
                owed.* -= paid;
            } else {
                _ = unpaid.remove(number);
                settled += 1;
            }
        } else {
            mistaken += 1;
        }
    }

    var owing: u64 = 0;
    var checksum: u64 = 0;
    var invoices = unpaid.iterator();
    while (invoices.next()) |invoice| {
        owing += invoice.value_ptr.*;
        checksum +%= invoice.key_ptr.* *% invoice.value_ptr.*;
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("settled {}\nmistaken {}\n", .{ settled, mistaken });
    try out.print("unpaid {}\nowing {} {}\n", .{ unpaid.count(), owing, checksum });
    try out.flush();
}
