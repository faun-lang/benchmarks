// Spectral norm: estimate the largest singular value of an infinite matrix by the power method.

fn entry(i: usize, j: usize) -> f64 {
    1.0 / ((i + j) * (i + j + 1) / 2 + i + 1) as f64
}

fn times(u: &[f64], out: &mut [f64]) {
    for (i, x) in out.iter_mut().enumerate() {
        *x = u.iter().enumerate().map(|(j, y)| entry(i, j) * y).sum();
    }
}

fn times_transposed(u: &[f64], out: &mut [f64]) {
    for (i, x) in out.iter_mut().enumerate() {
        *x = u.iter().enumerate().map(|(j, y)| entry(j, i) * y).sum();
    }
}

fn times_both(u: &[f64], out: &mut [f64]) {
    let mut v = vec![0.0; u.len()];
    times(u, &mut v);
    times_transposed(&v, out);
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(100);
    let mut u = vec![1.0; n];
    let mut v = vec![0.0; n];
    for _ in 0..10 {
        times_both(&u, &mut v);
        times_both(&v, &mut u);
    }
    let uv: f64 = u.iter().zip(&v).map(|(a, b)| a * b).sum();
    let vv: f64 = v.iter().map(|b| b * b).sum();
    println!("{:.9}", (uv / vv).sqrt());
}
