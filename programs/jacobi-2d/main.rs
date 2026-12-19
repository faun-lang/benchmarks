// Jacobi-2d: average each point of a grid with its four neighbours, into a second grid and back.

fn step(n: usize, from: &[f64], to: &mut [f64]) {
    for i in 1..n - 1 {
        for j in 1..n - 1 {
            to[i * n + j] = 0.2
                * (from[i * n + j]
                    + from[i * n + j - 1]
                    + from[i * n + j + 1]
                    + from[(i + 1) * n + j]
                    + from[(i - 1) * n + j]);
        }
    }
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut a = vec![0.0; n * n];
    let mut b = vec![0.0; n * n];
    for i in 0..n {
        for j in 0..n {
            a[i * n + j] = (i * (j + 2) + 2) as f64 / n as f64;
            b[i * n + j] = (i * (j + 3) + 3) as f64 / n as f64;
        }
    }
    for _ in 0..100 {
        step(n, &a, &mut b);
        step(n, &b, &mut a);
    }
    let sum: f64 = a.iter().sum();
    println!("{:.6}", sum / n as f64 / n as f64);
}
