// Fibonacci: find a Fibonacci number by the recursive definition.
import std;
import os;

recursive fn fibonacci(n: i64) -> i64 {
    if n < 2 { return n; }
    return fibonacci(n - 1) + fibonacci(n - 2);
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: fibonacci N"); }
    print(fibonacci(n));
}
