// Factor: factor random numbers into primes by Pollard's rho and Miller–Rabin.
const std = @import("std");

var state: u64 = 0;

fn nextRandom() u64 {
    state +%= 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

fn power(base_: u64, exponent_: u64, m: u64) u64 {
    var base = base_ % m;
    var exponent = exponent_;
    var result: u64 = 1;
    while (exponent > 0) : (exponent >>= 1) {
        if (exponent & 1 == 1) result = result * base % m;
        base = base * base % m;
    }
    return result;
}

fn gcd(a_: u64, b_: u64) u64 {
    var a = a_;
    var b = b_;
    while (b != 0) {
        const r = a % b;
        a = b;
        b = r;
    }
    return a;
}

// Miller–Rabin with the bases 2, 7 and 61, exact below 2^32.
fn isPrime(m: u64) bool {
    const s = @ctz(m - 1);
    const d = (m - 1) >> @intCast(s);
    bases: for ([_]u64{ 2, 7, 61 }) |a| {
        if (a >= m) continue;
        var x = power(a, d, m);
        if (x == 1 or x == m - 1) continue;
        for (1..s) |_| {
            x = x * x % m;
            if (x == m - 1) continue :bases;
        }
        return false;
    }
    return true;
}

// A divisor of the composite m other than 1 and m, by Pollard's rho with Floyd's cycle-finding.
fn rho(m: u64) u64 {
    var c: u64 = 1;
    while (true) : (c += 1) {
        var x: u64 = 2;
        var y: u64 = 2;
        var d: u64 = 1;
        while (d == 1) {
            x = (x * x + c) % m;
            y = (y * y + c) % m;
            y = (y * y + c) % m;
            d = gcd(if (x > y) x - y else y - x, m);
        }
        if (d != m) return d;
    }
}

fn factor(gpa: std.mem.Allocator, m: u64, primes: *std.ArrayList(u64)) !void {
    if (m == 1) return;
    if (isPrime(m)) return primes.append(gpa, m);
    const d = rho(m);
    try factor(gpa, d, primes);
    try factor(gpa, m / d, primes);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u64, args.next() orelse "1000", 10);

    var count: u64 = 0;
    var largest: u64 = 0;
    var smallest: u64 = 0;
    var primes: std.ArrayList(u64) = .empty;
    defer primes.deinit(gpa);
    for (0..n) |_| {
        var m = nextRandom() >> 32 | 1;
        primes.clearRetainingCapacity();
        // Rho does poorly on the smallest primes, so they are divided out first.
        for ([_]u64{ 3, 5, 7 }) |p| {
            while (m % p == 0) : (m /= p) try primes.append(gpa, p);
        }
        try factor(gpa, m, &primes);
        count += primes.items.len;
        if (primes.items.len > 0) {
            largest += std.mem.max(u64, primes.items);
            smallest += std.mem.min(u64, primes.items);
        }
    }

    var buffer: [128]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("factors {}\nlargest {}\nsmallest {}\n", .{ count, largest, smallest });
    try stdout.interface.flush();
}
