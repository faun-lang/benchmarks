// Sieve: count the primes up to 5000 with the sieve of Eratosthenes, as many times as asked.
// A Goose translation of Are We Fast Yet's benchmarks/C++/src/sieve.h (MIT), changed to take its number of iterations as an argument.
import std;
import os;

let NUM_FLAGS = 5000;

fn sieve(flags: bool[:], size: i64) -> i64 {
    var prime_count = 0;
    for i in 2..size + 1 {
        if flags[i - 1] {
            prime_count++;
            var k = i + i;
            while k <= size { flags[k - 1] = false; k += i; }
        }
    }
    return prime_count;
}

fn benchmark() -> i64 {
    var flags: bool[NUM_FLAGS] = [true; NUM_FLAGS];
    return sieve(flags, NUM_FLAGS);
}

fn verify_result(result: i64) -> bool { result == 669 }

fn main() {
    let iterations, ok = parse_int(args()[1]);
    guard ok else { abort("usage: sieve ITERATIONS"); }
    var total = 0;
    for run in iterations {
        let result = benchmark();
        guard verify_result(result) else { print("Benchmark failed with incorrect result"); exit(1); }
        total += result;
    }
    print("ok\n", total);
}
