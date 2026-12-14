// Sieve: count the primes up to 5000 with the sieve of Eratosthenes, as many times as asked.
// A Rust translation of Are We Fast Yet's benchmarks/C++/src/sieve.h (MIT), changed to take its number of iterations as an argument.

const NUM_FLAGS: usize = 5000;

fn sieve(flags: &mut [bool], size: usize) -> i32 {
    let mut prime_count = 0;
    for i in 2..=size {
        if flags[i - 1] {
            prime_count += 1;
            let mut k = i + i;
            while k <= size {
                flags[k - 1] = false;
                k += i;
            }
        }
    }
    prime_count
}

fn benchmark() -> i32 {
    let mut flags = [true; NUM_FLAGS];
    sieve(&mut flags, NUM_FLAGS)
}

fn verify_result(result: i32) -> bool {
    result == 669
}

fn main() {
    let iterations: u64 = match std::env::args().nth(1).and_then(|a| a.parse().ok()) {
        Some(n) if n > 0 => n,
        _ => {
            eprintln!("usage: sieve ITERATIONS");
            std::process::exit(2);
        }
    };
    let mut total: i64 = 0;
    for _ in 0..iterations {
        let result = benchmark();
        if !verify_result(result) {
            println!("Benchmark failed with incorrect result");
            std::process::exit(1);
        }
        total += result as i64;
    }
    println!("ok\n{total}");
}
