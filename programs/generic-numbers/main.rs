// Generic numbers: one polynomial evaluator used with integers, doubles and integers modulo a prime.

trait Number: Copy {
    const ZERO: Self;
    fn add(self, other: Self) -> Self;
    fn mul(self, other: Self) -> Self;
}

impl Number for u64 {
    const ZERO: Self = 0;
    fn add(self, other: Self) -> Self {
        self.wrapping_add(other)
    }
    fn mul(self, other: Self) -> Self {
        self.wrapping_mul(other)
    }
}

impl Number for f64 {
    const ZERO: Self = 0.0;
    fn add(self, other: Self) -> Self {
        self + other
    }
    fn mul(self, other: Self) -> Self {
        self * other
    }
}

const PRIME: u64 = 1_000_000_007;

#[derive(Clone, Copy)]
struct Modular(u64);

impl Number for Modular {
    const ZERO: Self = Modular(0);
    fn add(self, other: Self) -> Self {
        Modular((self.0 + other.0) % PRIME)
    }
    fn mul(self, other: Self) -> Self {
        Modular(self.0 * other.0 % PRIME)
    }
}

fn horner<T: Number>(coefficients: &[T], x: T) -> T {
    coefficients
        .iter()
        .rev()
        .fold(T::ZERO, |p, &c| p.mul(x).add(c))
}

fn sum_at<T: Number>(coefficients: &[T], points: &[T]) -> T {
    points
        .iter()
        .fold(T::ZERO, |sum, &x| sum.add(horner(coefficients, x)))
}

fn next_random(state: &mut u64) -> u64 {
    *state = state.wrapping_add(0x9e3779b97f4a7c15);
    let mut z = *state;
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

/// The sum at `count` points of the polynomial of degree 63, its
/// coefficients and then the points drawn from a fresh generator.
fn evaluate<T: Number>(count: usize, convert: impl Fn(u64) -> T) -> T {
    let mut state = 0;
    let mut draw = || convert(next_random(&mut state));
    let coefficients: Vec<T> = (0..64).map(|_| draw()).collect();
    let points: Vec<T> = (0..count).map(|_| draw()).collect();
    sum_at(&coefficients, &points)
}

fn main() {
    let count: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    println!("integers {}", evaluate(count, |draw| draw));
    let doubles = evaluate(count, |draw| {
        (draw >> 11) as f64 / 9007199254740992.0 * 2.0 - 1.0
    });
    println!("doubles {doubles:.9}");
    println!(
        "modular {}",
        evaluate(count, |draw| Modular(draw % PRIME)).0
    );
}
