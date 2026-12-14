// Spectral norm: ten rounds of the power method on an infinite matrix's corner.

fn entry(i: usize, j: usize) -> f64 {
    1.0 / ((i + j) * (i + j + 1) / 2 + i + 1) as f64
}

/// `u` multiplied by the matrix whose entries `at` gives.
fn times(u: &[f64], at: impl Fn(usize, usize) -> f64) -> Vec<f64> {
    (0..u.len())
        .map(|i| u.iter().enumerate().map(|(j, x)| at(i, j) * x).sum())
        .collect()
}

/// `u` multiplied by the matrix, then by its transpose.
fn times_ata(u: &[f64]) -> Vec<f64> {
    times(&times(u, entry), |i, j| entry(j, i))
}

fn dot(u: &[f64], v: &[f64]) -> f64 {
    u.iter().zip(v).map(|(a, b)| a * b).sum()
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|n| n.parse().ok())
        .expect("usage: spectral-norm N");
    let mut u = vec![1.0; n];
    let mut v = Vec::new();
    for _ in 0..10 {
        v = times_ata(&u);
        u = times_ata(&v);
    }
    println!("{:.9}", (dot(&u, &v) / dot(&v, &v)).sqrt());
}
