// Factor: factor random numbers into primes by Pollard's rho and Miller–Rabin.
import std;
import os;

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn power(base: u64, exponent: u64, m: u64) -> u64 {
    var b = base % m;
    var e = exponent;
    var result: u64 = 1;
    while e > 0 {
        if e & 1 == 1 { result = result * b % m; }
        b = b * b % m;
        e >>= 1;
    }
    return result;
}

fn gcd(a: u64, b: u64) -> u64 {
    var x = a;
    var y = b;
    while y != 0 {
        let r = x % y;
        x = y;
        y = r;
    }
    return x;
}

// Whether m passes Miller–Rabin's test with the base a, where m - 1 = d·2^s.
fn passes(a: u64, d: u64, s: i64, m: u64) -> bool {
    var x = power(a, d, m);
    if x == 1 || x == m - 1 { return true; }
    for r in 1..s {
        x = x * x % m;
        if x == m - 1 { return true; }
    }
    return false;
}

// Miller–Rabin with the bases 2, 7 and 61, exact below 2^32.
fn is_prime(m: u64) -> bool {
    let s = ctz(m - 1);
    let d = (m - 1) >> s;
    for a in [2 as u64, 7, 61] {
        if a < m && !passes(a, d, s, m) { return false; }
    }
    return true;
}

// A divisor of the composite m other than 1 and m, by Pollard's rho with Floyd's cycle-finding.
fn rho(m: u64) -> u64 {
    var c: u64 = 1;
    loop {
        var x: u64 = 2;
        var y: u64 = 2;
        var d: u64 = 1;
        while d == 1 {
            x = (x * x + c) % m;
            y = (y * y + c) % m;
            y = (y * y + c) % m;
            d = gcd(if x > y { x - y } else { y - x }, m);
        }
        if d != m { return d; }
        c += 1;
    }
}

recursive fn factor(m: u64, primes: u64[>..]&) {
    if m == 1 { return; }
    if is_prime(m) {
        primes.push(m);
        return;
    }
    let d = rho(m);
    factor(d, primes);
    factor(m / d, primes);
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: factor N"); }
    var state: u64 = 0;
    var count = 0;
    var largest: u64 = 0;
    var smallest: u64 = 0;
    var primes: u64[>..] = [];
    for i in n {
        var m = next_random(state) >> 32 | 1;
        primes.clear();
        // Rho does poorly on the smallest primes, so they are divided out first.
        for p in [3 as u64, 5, 7] {
            while m % p == 0 {
                primes.push(p);
                m /= p;
            }
        }
        factor(m, primes);
        count += primes.len;
        if primes.len > 0 {
            largest += max(primes);
            smallest += min(primes);
        }
    }
    print("factors ", count);
    print("largest ", largest);
    print("smallest ", smallest);
}
