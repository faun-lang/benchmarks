// Correlation: the correlation matrix of a data set's columns, after
// PolyBench/C 4.2.1's datamining/correlation (OSU), the data made from the
// round's number each round.
import std;
import math;
import os;

let ROUNDS = 2;

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: correlation SIZE"); }
    // As many columns as rows.
    let m, ok = parse_int(given[1]);
    guard ok else { abort("usage: correlation SIZE"); }
    let n = m;
    let float_n = n as f64;
    let eps = 0.1;
    var data: f64[>..] = [];
    data.resize(n * m, 0.0);
    var corr: f64[>..] = [];
    corr.resize(m * m, 0.0);
    var mean: f64[>..] = [];
    mean.resize(m, 0.0);
    var stddev: f64[>..] = [];
    stddev.resize(m, 0.0);
    // Each value, in millionths, cut to a whole number and summed.
    var checksum = 0;
    for r in ROUNDS {
        for i in n {
            for j in m { data[i * m + j] = ((i * j + r) % m) as f64 / m as f64; }
        }
        for j in m {
            mean[j] = 0.0;
            for i in n { mean[j] += data[i * m + j]; }
            mean[j] /= float_n;
        }
        for j in m {
            stddev[j] = 0.0;
            for i in n { stddev[j] += (data[i * m + j] - mean[j]) * (data[i * m + j] - mean[j]); }
            stddev[j] /= float_n;
            stddev[j] = sqrt(stddev[j]);
            if stddev[j] <= eps { stddev[j] = 1.0; }
        }
        for i in n {
            for j in m {
                data[i * m + j] -= mean[j];
                data[i * m + j] /= sqrt(float_n) * stddev[j];
            }
        }
        for i in m - 1 {
            corr[i * m + i] = 1.0;
            for j in i + 1..m {
                corr[i * m + j] = 0.0;
                for k in n { corr[i * m + j] += data[k * m + i] * data[k * m + j]; }
                corr[j * m + i] = corr[i * m + j];
            }
        }
        corr[(m - 1) * m + m - 1] = 1.0;
        for v in corr { checksum += (v * 1000000.0) as i64; }
    }
    print(m);
    print(checksum);
}
