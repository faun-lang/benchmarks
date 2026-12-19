// Spectral norm, after the benchmarks game's C program by Sebastien Loisel:
// the matrix's entries are worked out as they are needed.
import std;
import math;
import os;

fn eval_a(i: i64, j: i64) -> f64 { 1.0 / ((i + j) * (i + j + 1) / 2 + i + 1) }

fn times_u(u: f64[:], au: f64[:]) {
    for i in au.len {
        var sum = 0.0;
        for j in u.len { sum += eval_a(i, j) * u[j]; }
        au[i] = sum;
    }
}

fn times_transposed_u(u: f64[:], au: f64[:]) {
    for i in au.len {
        var sum = 0.0;
        for j in u.len { sum += eval_a(j, i) * u[j]; }
        au[i] = sum;
    }
}

fn times_ata_u(u: f64[:], atau: f64[:]) {
    var v: f64[>..] = [];
    v.push_n(0.0, u.len);
    times_u(u, v);
    times_transposed_u(v, atau);
}

fn main() {
    let given = args();
    var n = 100;
    if given.len > 1 { let parsed, ok = parse_int(given[1]); if ok { n = parsed; } }
    var u: f64[>..] = [];
    u.push_n(1.0, n);
    var v: f64[>..] = [];
    v.push_n(0.0, n);
    for i in 10 {
        times_ata_u(u, v);
        times_ata_u(v, u);
    }
    var vbv = 0.0;
    var vv = 0.0;
    for i in n { vbv += u[i] * v[i]; vv += v[i] * v[i]; }
    var line: u8[>..] = [];
    format_flt(line, sqrt(vbv / vv), 9);
    print(line);
}
