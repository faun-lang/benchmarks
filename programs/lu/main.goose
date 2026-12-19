// LU: factor a matrix into lower and upper triangles in place, without
// pivoting, after PolyBench/C 4.2.1's linear-algebra/solvers/lu (OSU), the
// matrix made from the round's number each round.
import std;
import os;

let ROUNDS = 2;

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: lu SIZE"); }
    let n, ok = parse_int(given[1]);
    guard ok else { abort("usage: lu SIZE"); }
    var a: f64[>..] = [];
    a.resize(n * n, 0.0);
    // Each value, in millionths, cut to a whole number and summed.
    var checksum = 0;
    for r in ROUNDS {
        // Diagonally dominant, so that it factors without pivoting.
        for i in n {
            for j in n {
                if i == j { a[i * n + j] = n as f64; } else { a[i * n + j] = ((i + j + r) % n) as f64 / n as f64; }
            }
        }
        for i in n {
            for j in i {
                for k in j { a[i * n + j] -= a[i * n + k] * a[k * n + j]; }
                a[i * n + j] /= a[j * n + j];
            }
            for j in i..n {
                for k in i { a[i * n + j] -= a[i * n + k] * a[k * n + j]; }
            }
        }
        for v in a { checksum += (v * 1000000.0) as i64; }
    }
    print(n);
    print(checksum);
}
