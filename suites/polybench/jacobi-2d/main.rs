// Jacobi-2d: a five-point stencil averaged from one grid into another and
// back, for a number of time steps, after PolyBench/C 4.2.1's
// stencils/jacobi-2d (OSU), its input made from the round's number each round.

const ROUNDS: usize = 4;
const TSTEPS: usize = 100;

fn main() {
    let n: usize = std::env::args().nth(1).unwrap().parse().unwrap();
    let mut a = vec![0.0f64; n * n];
    let mut b = vec![0.0f64; n * n];
    // Each value, in millionths, cut to a whole number and summed.
    let mut checksum: i64 = 0;
    for r in 0..ROUNDS {
        for i in 0..n {
            for j in 0..n {
                a[i * n + j] = (i * (j + 2) + 2 + r) as f64 / n as f64;
                b[i * n + j] = (i * (j + 3) + 3 + r) as f64 / n as f64;
            }
        }
        for _ in 0..TSTEPS {
            for i in 1..n - 1 {
                for j in 1..n - 1 {
                    b[i * n + j] = 0.2
                        * (a[i * n + j]
                            + a[i * n + j - 1]
                            + a[i * n + 1 + j]
                            + a[(1 + i) * n + j]
                            + a[(i - 1) * n + j]);
                }
            }
            for i in 1..n - 1 {
                for j in 1..n - 1 {
                    a[i * n + j] = 0.2
                        * (b[i * n + j]
                            + b[i * n + j - 1]
                            + b[i * n + 1 + j]
                            + b[(1 + i) * n + j]
                            + b[(i - 1) * n + j]);
                }
            }
        }
        for v in &a {
            checksum += (v * 1000000.0) as i64;
        }
    }
    println!("{n}\n{checksum}");
}
