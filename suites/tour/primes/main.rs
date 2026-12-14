// Primes: count the primes below a limit with the sieve of Eratosthenes.

fn sieve(limit: usize) -> Vec<bool> {
    let mut prime = vec![true; limit];
    prime.iter_mut().take(2).for_each(|prime| *prime = false);
    let mut n = 2;
    while n * n < limit {
        if prime[n] {
            for multiple in (n * n..limit).step_by(n) {
                prime[multiple] = false;
            }
        }
        n += 1;
    }
    prime
}

fn main() {
    let limit: usize = std::env::args()
        .nth(1)
        .and_then(|limit| limit.parse().ok())
        .expect("usage: primes LIMIT");
    let count = sieve(limit).into_iter().filter(|&prime| prime).count();
    println!("{count} primes below {limit}");
}
