// Generic numbers: one polynomial evaluator used with integers, doubles and integers modulo a prime.
import std;
import os;

let PRIME: u64 = 1000000007;

// A number type has an `add` and a `mul` of its own, which the generic
// functions call by name, and its default value is its zero.
fn add(a: u64, b: u64) -> u64 { a + b }
fn mul(a: u64, b: u64) -> u64 { a * b }

fn add(a: f64, b: f64) -> f64 { a + b }
fn mul(a: f64, b: f64) -> f64 { a * b }

// A struct's `+` and `*` would work element by element, without the modulus.
struct Modular { value: u64 }

fn add(a: Modular, b: Modular) -> Modular { Modular { (a.value + b.value) % PRIME } }
fn mul(a: Modular, b: Modular) -> Modular { Modular { a.value * b.value % PRIME } }

fn horner<T>(coefficients: T[:], x: T) -> T {
    var p = default<T>();
    var j = coefficients.len;
    while j > 0 {
        j -= 1;
        p = p.mul(x).add(coefficients[j]);
    }
    return p;
}

fn sum_at<T>(coefficients: T[:], points: T[:]) -> T {
    var sum = default<T>();
    for x in points { sum = sum.add(horner(coefficients, x)); }
    return sum;
}

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// The sum at `count` points of the polynomial of degree 63, its
// coefficients and then the points drawn from a fresh generator.
fn evaluate<T, Convert>(count: i64) -> T {
    var state: u64 = 0;
    var coefficients: T[>..] = [];
    for i in 64 { coefficients.push(Convert(next_random(state))); }
    var points: T[>..] = [];
    for i in count { points.push(Convert(next_random(state))); }
    return sum_at(coefficients, points);
}

fn main() {
    let count, ok = parse_int(args()[1]);
    guard ok else { abort("usage: generic-numbers N"); }
    print("integers ", evaluate<u64>(count) { draw => draw });
    var line: u8[>..] = [];
    format_flt(line, evaluate<f64>(count) { draw => (draw >> 11) as f64 / 9007199254740992.0 * 2.0 - 1.0 }, 9);
    print("doubles ", line);
    print("modular ", evaluate<Modular>(count) { draw => Modular { draw % PRIME } }.value);
}
