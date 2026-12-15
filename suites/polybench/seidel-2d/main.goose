// Seidel-2d: a nine-point stencil averaged in place, each point from its
// neighbours already updated above and to the left, for a number of time
// steps, after PolyBench/C 4.2.1's stencils/seidel-2d (OSU), its input made
// from the round's number each round.
import std;
import os;

let ROUNDS = 4;
let TSTEPS = 20;

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: seidel-2d SIZE"); }
    let n, ok = parse_int(given[1]);
    guard ok else { abort("usage: seidel-2d SIZE"); }
    var a: f64[>..] = [];
    a.resize(n * n, 0.0);
    // Each value, in millionths, cut to a whole number and summed.
    var checksum = 0;
    for r in ROUNDS {
        for i in n {
            for j in n { a[i * n + j] = (i * (j + 2) + 2 + r) as f64 / n as f64; }
        }
        for t in TSTEPS {
            for i in 1..n - 1 {
                for j in 1..n - 1 {
                    a[i * n + j] = (a[(i - 1) * n + j - 1] + a[(i - 1) * n + j] + a[(i - 1) * n + j + 1] +
                        a[i * n + j - 1] + a[i * n + j] + a[i * n + j + 1] +
                        a[(i + 1) * n + j - 1] + a[(i + 1) * n + j] + a[(i + 1) * n + j + 1]) / 9.0;
                }
            }
        }
        for v in a { checksum += (v * 1000000.0) as i64; }
    }
    print(n);
    print(checksum);
}
