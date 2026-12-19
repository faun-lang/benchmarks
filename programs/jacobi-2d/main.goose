// Jacobi-2d: average each point of a grid with its four neighbours, into a second grid and back.
import std;
import os;

fn step(n: i64, from: f64[:], to: f64[:]) {
    for i in 1..n - 1 {
        for j in 1..n - 1 {
            to[i * n + j] = 0.2 * (from[i * n + j] + from[i * n + j - 1] + from[i * n + j + 1] + from[(i + 1) * n + j] + from[(i - 1) * n + j]);
        }
    }
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: jacobi-2d N"); }
    var a: f64[>..] = [];
    var b: f64[>..] = [];
    for i in n {
        for j in n {
            a.push((i * (j + 2) + 2) as f64 / n);
            b.push((i * (j + 3) + 3) as f64 / n);
        }
    }
    for t in 100 {
        step(n, a, b);
        step(n, b, a);
    }
    var sum = 0.0;
    for x in a { sum += x; }
    var line: u8[>..] = [];
    format_flt(line, sum / n / n, 6);
    print(line);
}
