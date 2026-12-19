// Seidel-2d: a nine-point stencil averaged in place, each point from its
// neighbours already updated above and to the left, for a number of time
// steps, after PolyBench/C 4.2.1's stencils/seidel-2d (OSU), its input made
// from the round's number each round.

const ROUNDS: usize = 4;
const TSTEPS: usize = 20;

fn main() {
    let n: usize = std::env::args().nth(1).unwrap().parse().unwrap();
    let mut a = vec![0.0f64; n * n];
    // Each value, in millionths, cut to a whole number and summed.
    let mut checksum: i64 = 0;
    for r in 0..ROUNDS {
        for i in 0..n {
            for j in 0..n {
                a[i * n + j] = (i * (j + 2) + 2 + r) as f64 / n as f64;
            }
        }
        for _ in 0..TSTEPS {
            for i in 1..=n - 2 {
                for j in 1..=n - 2 {
                    a[i * n + j] = (a[(i - 1) * n + j - 1]
                        + a[(i - 1) * n + j]
                        + a[(i - 1) * n + j + 1]
                        + a[i * n + j - 1]
                        + a[i * n + j]
                        + a[i * n + j + 1]
                        + a[(i + 1) * n + j - 1]
                        + a[(i + 1) * n + j]
                        + a[(i + 1) * n + j + 1])
                        / 9.0;
                }
            }
        }
        for v in &a {
            checksum += (v * 1000000.0) as i64;
        }
    }
    println!("{n}\n{checksum}");
}
