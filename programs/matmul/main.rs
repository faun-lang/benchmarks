// Matmul: multiply two n-by-n matrices of doubles by the plain triple loop.

fn generate(n: usize) -> Vec<f64> {
    let scale = 1.0 / n as f64 / n as f64;
    let mut a = vec![0.0; n * n];
    for i in 0..n {
        for j in 0..n {
            a[i * n + j] = scale * (i as f64 - j as f64) * (i + j) as f64;
        }
    }
    a
}

fn multiply(n: usize, a: &[f64], b: &[f64]) -> Vec<f64> {
    let mut c = vec![0.0; n * n];
    for i in 0..n {
        for k in 0..n {
            for j in 0..n {
                c[i * n + j] += a[i * n + k] * b[k * n + j];
            }
        }
    }
    c
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let a = generate(n);
    let b = generate(n);
    let c = multiply(n, &a, &b);
    println!("{:.6}", c[n / 2 * n + n / 2]);
}
