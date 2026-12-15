// Sieve: count the primes up to 5000 with the sieve of Eratosthenes, as many times as asked.
// This repo's Zig, after Are We Fast Yet's benchmarks/C++/src/sieve.h (MIT),
// changed to take its number of iterations as an argument.

const std = @import("std");

const num_flags = 5000;

fn sieve(flags: []bool) i32 {
    var prime_count: i32 = 0;
    for (2..flags.len + 1) |i| {
        if (flags[i - 1]) {
            prime_count += 1;
            var k = i + i;
            while (k <= flags.len) : (k += i) flags[k - 1] = false;
        }
    }
    return prime_count;
}

fn benchmark() i32 {
    var flags: [num_flags]bool = undefined;
    @memset(&flags, true);
    return sieve(&flags);
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const iterations = try std.fmt.parseInt(i64, args.next() orelse return error.Usage, 10);

    var buf: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    var total: i64 = 0;
    for (0..@intCast(iterations)) |_| {
        const result = benchmark();
        if (result != 669) {
            try out.writeAll("Benchmark failed with incorrect result\n");
            try out.flush();
            std.process.exit(1);
        }
        total += result;
    }
    try out.print("ok\n{d}\n", .{total});
    try out.flush();
}
