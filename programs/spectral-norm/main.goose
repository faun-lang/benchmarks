// Spectral norm: estimate the largest singular value of an infinite matrix by the power method.
import std;
import math;
import os;

fn entry(i: i64, j: i64) -> f64 { 1.0 / ((i + j) * (i + j + 1) / 2 + i + 1) }

fn times(u: f64[:], out: f64[:]) {
    for i in out.len {
        var sum = 0.0;
        for j in u.len { sum += entry(i, j) * u[j]; }
        out[i] = sum;
    }
}

fn times_transposed(u: f64[:], out: f64[:]) {
    for i in out.len {
        var sum = 0.0;
        for j in u.len { sum += entry(j, i) * u[j]; }
        out[i] = sum;
    }
}

fn times_both(u: f64[:], out: f64[:]) {
    var v: f64[>..] = [];
    v.push_n(0.0, u.len);
    times(u, v);
    times_transposed(v, out);
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: spectral-norm N"); }
    var u: f64[>..] = [];
    u.push_n(1.0, n);
    var v: f64[>..] = [];
    v.push_n(0.0, n);
    for i in 10 {
        times_both(u, v);
        times_both(v, u);
    }
    var uv = 0.0;
    var vv = 0.0;
    for i in n {
        uv += u[i] * v[i];
        vv += v[i] * v[i];
    }
    var line: u8[>..] = [];
    format_flt(line, sqrt(uv / vv), 9);
    print(line);
}
