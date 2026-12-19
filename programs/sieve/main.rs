// Sieve: count the primes up to a limit, and xor them together, by a sieve of Eratosthenes over the odd numbers, one bit for each.
// hbench's benchmarks/01_sieve/bench.rs (BSD-3-Clause), changed only to take its size as its argument.
fn run_sieve(limit: usize) -> (u64, u64) {
    let max_k = (limit - 1) >> 1;
    let nbytes = (max_k >> 3) + 1;
    let mut bits = vec![0u8; nbytes];

    let mut k: usize = 1;
    loop {
        let p = (k << 1) + 1;
        if p * p > limit {
            break;
        }
        if ((bits[k >> 3] >> (k & 7)) & 1) == 0 {
            let mut j = (p * p - 1) >> 1;
            while j <= max_k {
                bits[j >> 3] |= 1u8 << (j & 7);
                j += p;
            }
        }
        k += 1;
    }

    let mut count: u64 = 1;
    let mut xsum: u64 = 2;
    for k in 1..=max_k {
        if ((bits[k >> 3] >> (k & 7)) & 1) == 0 {
            count += 1;
            xsum ^= ((k << 1) + 1) as u64;
        }
    }
    (count, xsum)
}

fn main() {
    let limit = std::env::args()
        .nth(1)
        .and_then(|s| s.parse().ok())
        .unwrap_or(100_000_000);
    let (count, xsum) = run_sieve(limit);
    println!("RESULT={}:{}", count, xsum);
}
