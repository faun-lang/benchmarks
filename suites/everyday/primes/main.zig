// Primes: count the primes below a limit with the sieve of Eratosthenes.

const std = @import("std");

fn sieve(gpa: std.mem.Allocator, limit: usize) ![]bool {
    const prime = try gpa.alloc(bool, limit);
    @memset(prime, true);
    @memset(prime[0..@min(2, limit)], false);
    var n: usize = 2;
    while (n * n < limit) : (n += 1) {
        if (prime[n]) {
            var multiple = n * n;
            while (multiple < limit) : (multiple += n) prime[multiple] = false;
        }
    }
    return prime;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const limit = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);
    const prime = try sieve(gpa, limit);
    defer gpa.free(prime);
    const count = std.mem.countScalar(bool, prime, true);

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d} primes below {d}\n", .{ count, limit });
    try stdout.interface.flush();
}
