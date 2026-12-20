// Conjugate gradient: solve a sparse symmetric system stored in compressed rows.
import std;
import math;
import os;

let ROUNDS = 20;

struct Edge { from: i64, to: i64, weight: f64 }

// SplitMix64.
fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn fraction(state: u64&) -> f64 {
    return (next_random(state) >> 11) as f64 / 9007199254740992.0;
}

// Row i's entries are columns[starts[i]..starts[i + 1]], its diagonal first.
fn multiply(starts: i64[:], columns: i64[:], values: f64[:], p: f64[:], q: f64[:]) {
    for i in q.len {
        var sum = 0.0;
        for k in starts[i]..starts[i + 1] { sum += values[k] * p[columns[k]]; }
        q[i] = sum;
    }
}

fn dot(u: f64[:], v: f64[:]) -> f64 {
    var sum = 0.0;
    for i in u.len { sum += u[i] * v[i]; }
    return sum;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: conjugate-gradient N"); }
    var state: u64 = 0;
    var edges: Edge[>..] = [];
    for k in 4 * n {
        let i = (next_random(state) % n as u64) as i64;
        let j = (next_random(state) % n as u64) as i64;
        let w = fraction(state);
        if i != j { edges.push(Edge { from: i, to: j, weight: w }); }
    }

    var starts: i64[>..] = [];
    starts.push(0);
    starts.push_n(1, n);
    for e in edges {
        starts[e.from + 1] += 1;
        starts[e.to + 1] += 1;
    }
    for i in n { starts[i + 1] += starts[i]; }
    var columns: i64[>..] = [];
    var values: f64[>..] = [];
    columns.push_n(0, starts[n]);
    values.push_n(0.0, starts[n]);
    var filled: i64[>..] = [];
    for i in n { filled.push(starts[i] + 1); }
    for e in edges {
        columns[filled[e.from]] = e.to;
        values[filled[e.from]] = -e.weight;
        filled[e.from] += 1;
        columns[filled[e.to]] = e.from;
        values[filled[e.to]] = -e.weight;
        filled[e.to] += 1;
    }
    for i in n {
        var sum = 0.0;
        for k in starts[i] + 1..starts[i + 1] { sum -= values[k]; }
        columns[starts[i]] = i;
        values[starts[i]] = 1.0 + sum;
    }

    var x: f64[>..] = [];
    var r: f64[>..] = [];
    var q: f64[>..] = [];
    x.push_n(0.0, n);
    for i in n { r.push(fraction(state)); }
    var p = copy(r);
    q.push_n(0.0, n);

    var rr = dot(r, r);
    for round in ROUNDS {
        multiply(starts, columns, values, p, q);
        let alpha = rr / dot(p, q);
        for i in n {
            x[i] += alpha * p[i];
            r[i] -= alpha * q[i];
        }
        let next = dot(r, r);
        let beta = next / rr;
        for i in n { p[i] = r[i] + beta * p[i]; }
        rr = next;
    }

    var sum = 0.0;
    for value in x { sum += value; }
    var line: u8[>..] = [];
    format_flt(line, sqrt(rr), 9);
    print("residual ", line);
    line.clear();
    format_flt(line, sum, 9);
    print("sum ", line);
}
