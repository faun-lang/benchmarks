// Correlation: the correlation matrix of a data set's columns, after
// PolyBench/C 4.2.1's datamining/correlation (OSU), the data made from the
// round's number each round.

const ROUNDS: usize = 2;

fn main() {
    // As many columns as rows.
    let m: usize = std::env::args().nth(1).unwrap().parse().unwrap();
    let n = m;
    let float_n = n as f64;
    let eps = 0.1;
    let mut data = vec![0.0f64; n * m];
    let mut corr = vec![0.0f64; m * m];
    let mut mean = vec![0.0f64; m];
    let mut stddev = vec![0.0f64; m];
    // Each value, in millionths, cut to a whole number and summed.
    let mut checksum: i64 = 0;
    for r in 0..ROUNDS {
        for i in 0..n {
            for j in 0..m {
                data[i * m + j] = ((i * j + r) % m) as f64 / m as f64;
            }
        }
        for j in 0..m {
            mean[j] = 0.0;
            for i in 0..n {
                mean[j] += data[i * m + j];
            }
            mean[j] /= float_n;
        }
        for j in 0..m {
            stddev[j] = 0.0;
            for i in 0..n {
                stddev[j] += (data[i * m + j] - mean[j]) * (data[i * m + j] - mean[j]);
            }
            stddev[j] /= float_n;
            stddev[j] = stddev[j].sqrt();
            stddev[j] = if stddev[j] <= eps { 1.0 } else { stddev[j] };
        }
        for i in 0..n {
            for j in 0..m {
                data[i * m + j] -= mean[j];
                data[i * m + j] /= float_n.sqrt() * stddev[j];
            }
        }
        for i in 0..m - 1 {
            corr[i * m + i] = 1.0;
            for j in i + 1..m {
                corr[i * m + j] = 0.0;
                for k in 0..n {
                    corr[i * m + j] += data[k * m + i] * data[k * m + j];
                }
                corr[j * m + i] = corr[i * m + j];
            }
        }
        corr[(m - 1) * m + m - 1] = 1.0;
        for v in &corr {
            checksum += (v * 1000000.0) as i64;
        }
    }
    println!("{m}\n{checksum}");
}
