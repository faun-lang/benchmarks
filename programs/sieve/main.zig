// Sieve: count the primes up to a limit, and xor them together, by a sieve of Eratosthenes over the odd numbers, one bit for each.
// hbench's benchmarks/01_sieve/bench.zig (BSD-3-Clause), changed only to take its size as its argument.
const std = @import("std");

const SieveResult = struct {
    count: u64,
    xsum: u64,
};

fn runSieve(alloc: std.mem.Allocator, limit: usize) !SieveResult {
    const max_k: usize = (limit - 1) >> 1;
    const nbytes: usize = (max_k >> 3) + 1;
    const bits = try alloc.alloc(u8, nbytes);
    defer alloc.free(bits);
    @memset(bits, 0);

    var k: usize = 1;
    while (true) : (k += 1) {
        const p: usize = (k << 1) + 1;
        if (p * p > limit) break;
        if (((bits[k >> 3] >> @as(u3, @truncate(k))) & 1) == 0) {
            var j: usize = (p * p - 1) >> 1;
            while (j <= max_k) : (j += p) {
                bits[j >> 3] |= @as(u8, 1) << @as(u3, @truncate(j));
            }
        }
    }

    var count: u64 = 1;
    var xsum: u64 = 2;
    for (1..max_k + 1) |idx| {
        if (((bits[idx >> 3] >> @as(u3, @truncate(idx))) & 1) == 0) {
            count += 1;
            xsum ^= @as(u64, (idx << 1) + 1);
        }
    }

    return .{ .count = count, .xsum = xsum };
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const limit = try std.fmt.parseInt(usize, args.next() orelse "100000000", 10);
    const res = try runSieve(std.heap.smp_allocator, limit);
    var buf: [128]u8 = undefined;
    const line = try std.fmt.bufPrint(&buf, "RESULT={d}:{d}\n", .{ res.count, res.xsum });
    try std.Io.File.stdout().writeStreamingAll(std.Io.Threaded.global_single_threaded.io(), line);
}
