// Factor: factor random numbers into primes by Pollard's rho and Miller–Rabin.

struct SplitMix64(u64);

impl SplitMix64 {
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9e3779b97f4a7c15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
        z ^ (z >> 31)
    }
}

fn power(mut base: u64, mut exponent: u64, m: u64) -> u64 {
    let mut result = 1;
    base %= m;
    while exponent > 0 {
        if exponent & 1 == 1 {
            result = result * base % m;
        }
        base = base * base % m;
        exponent >>= 1;
    }
    result
}

fn gcd(mut a: u64, mut b: u64) -> u64 {
    while b != 0 {
        (a, b) = (b, a % b);
    }
    a
}

/// Miller–Rabin with the bases 2, 7 and 61, exact below 2^32.
fn is_prime(m: u64) -> bool {
    let s = (m - 1).trailing_zeros();
    let d = (m - 1) >> s;
    [2, 7, 61].into_iter().filter(|&a| a < m).all(|a| {
        let mut x = power(a, d, m);
        if x == 1 || x == m - 1 {
            return true;
        }
        (1..s).any(|_| {
            x = x * x % m;
            x == m - 1
        })
    })
}

/// A divisor of the composite m other than 1 and m, by Pollard's rho with Floyd's cycle-finding.
fn rho(m: u64) -> u64 {
    for c in 1.. {
        let f = |v: u64| (v * v + c) % m;
        let (mut x, mut y, mut d) = (2, 2, 1);
        while d == 1 {
            x = f(x);
            y = f(f(y));
            d = gcd(x.abs_diff(y), m);
        }
        if d != m {
            return d;
        }
    }
    unreachable!()
}

fn factor(m: u64, primes: &mut Vec<u64>) {
    if m == 1 {
        return;
    }
    if is_prime(m) {
        primes.push(m);
        return;
    }
    let d = rho(m);
    factor(d, primes);
    factor(m / d, primes);
}

fn main() {
    let n: u64 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut random = SplitMix64(0);
    let (mut count, mut largest, mut smallest) = (0, 0, 0);
    let mut primes = Vec::new();
    for _ in 0..n {
        let mut m = random.next() >> 32 | 1;
        primes.clear();
        // Rho does poorly on the smallest primes, so they are divided out first.
        for p in [3, 5, 7] {
            while m % p == 0 {
                primes.push(p);
                m /= p;
            }
        }
        factor(m, &mut primes);
        count += primes.len();
        largest += primes.iter().max().unwrap_or(&0);
        smallest += primes.iter().min().unwrap_or(&0);
    }
    println!("factors {count}\nlargest {largest}\nsmallest {smallest}");
}
