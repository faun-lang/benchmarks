// Primes: count the primes below a limit with the sieve of Eratosthenes.
import std;
import os;

fn sieve(limit: i64) -> bool[>..] {
    var prime: bool[>..] = [];
    for n in limit { prime.push(n >= 2); }
    var n = 2;
    while n * n < limit {
        if prime[n] {
            var multiple = n * n;
            while multiple < limit { prime[multiple] = false; multiple += n; }
        }
        n++;
    }
    return prime;
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: primes LIMIT"); }
    let limit, ok = parse_int(given[1]);
    guard ok else { abort("usage: primes LIMIT"); }
    let prime = sieve(limit);
    let count = prime.count() { it };
    print(count, " primes below ", limit);
}
