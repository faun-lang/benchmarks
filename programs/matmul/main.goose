// Matmul: multiply two n-by-n matrices of doubles by the plain triple loop.
import std;
import os;

fn generate(n: i64) -> f64[>..] {
    var a: f64[>..] = [];
    let scale = 1.0 / n / n;
    for i in n {
        for j in n { a.push(scale * (i - j) * (i + j)); }
    }
    return a;
}

fn multiply(n: i64, a: f64[:], b: f64[:]) -> f64[>..] {
    var c: f64[>..] = [];
    c.resize(n * n, 0.0);
    for i in n {
        for k in n {
            for j in n { c[i * n + j] += a[i * n + k] * b[k * n + j]; }
        }
    }
    return c;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: matmul N"); }
    let a = generate(n);
    let b = generate(n);
    let c = multiply(n, a, b);
    var line: u8[>..] = [];
    format_flt(line, c[n / 2 * n + n / 2], 6);
    print(line);
}
