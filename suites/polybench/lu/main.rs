// LU: factor a matrix into lower and upper triangles in place, without
// pivoting, after PolyBench/C 4.2.1's linear-algebra/solvers/lu (OSU), the
// matrix made from the round's number each round.

const ROUNDS: usize = 2;

fn main() {
    let n: usize = std::env::args().nth(1).unwrap().parse().unwrap();
    let mut a = vec![0.0f64; n * n];
    // Each value, in millionths, cut to a whole number and summed.
    let mut checksum: i64 = 0;
    for r in 0..ROUNDS {
        // Diagonally dominant, so that it factors without pivoting.
        for i in 0..n {
            for j in 0..n {
                a[i * n + j] = if i == j {
                    n as f64
                } else {
                    ((i + j + r) % n) as f64 / n as f64
                };
            }
        }
        for i in 0..n {
            for j in 0..i {
                for k in 0..j {
                    a[i * n + j] -= a[i * n + k] * a[k * n + j];
                }
                a[i * n + j] /= a[j * n + j];
            }
            for j in i..n {
                for k in 0..i {
                    a[i * n + j] -= a[i * n + k] * a[k * n + j];
                }
            }
        }
        for v in &a {
            checksum += (v * 1000000.0) as i64;
        }
    }
    println!("{n}\n{checksum}");
}
