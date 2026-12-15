// The expression problem: three kinds of expression, three operations on them.
import std;
import os;

enum Expr {
    Number { n: u64 },
    Add { a: Expr..&<u32>, b: Expr..&<u32> },
    Multiply { a: Expr..&<u32>, b: Expr..&<u32> },
}

// The expression as built, and its simplified copy, each in a pool of its own.
var built: Expr..[>..] = [];
var simple: Expr..[>..] = [];

recursive fn count(e: Expr..&) -> i64 {
    match e {
        Number => 1,
        Add &x => 1 + count(x.a) + count(x.b),
        Multiply &x => 1 + count(x.a) + count(x.b),
    }
}

recursive fn evaluate(e: Expr..&) -> u64 {
    match e {
        Number x => x.n,
        Add &x => evaluate(x.a) + evaluate(x.b),
        Multiply &x => evaluate(x.a) * evaluate(x.b),
    }
}

fn is(e: Expr..&, n: u64) -> bool {
    match e {
        Number x => x.n == n,
        _ => false,
    }
}

recursive fn simplify(e: Expr..&) -> Expr..& {
    match e {
        Number x => simple.push(Expr.Number { n: x.n }),
        Add &x => {
            let a: Expr..& = simplify(x.a);
            let b: Expr..& = simplify(x.b);
            if is(a, 0) { b } else if is(b, 0) { a } else { simple.push(Expr.Add { a: a, b: b }) }
        },
        Multiply &x => {
            let a: Expr..& = simplify(x.a);
            let b: Expr..& = simplify(x.b);
            if is(a, 0) || is(b, 0) { simple.push(Expr.Number { n: 0 }) }
            else if is(a, 1) { b } else if is(b, 1) { a }
            else { simple.push(Expr.Multiply { a: a, b: b }) }
        },
    }
}

fn next(seed: u64) -> u64 { seed * 6364136223846793005 + 1442695040888963407 }

// An expression `depth` deep, its shape and numbers picked by `seed`.
recursive fn build(depth: i64, seed: u64) -> Expr..& {
    if depth == 0 { return built.push(Expr.Number { n: (seed >> 33) % 4 }); }
    let a: Expr..& = build(depth - 1, next(seed));
    let b: Expr..& = build(depth - 1, next(seed + 1));
    if (seed >> 40) % 2 == 0 { return built.push(Expr.Add { a: a, b: b }); }
    return built.push(Expr.Multiply { a: a, b: b });
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: expression-problem DEPTH"); }
    let depth, ok = parse_int(given[1]);
    guard ok else { abort("usage: expression-problem DEPTH"); }
    let expr: Expr..& = build(depth, 1);
    let simplified: Expr..& = simplify(expr);
    print(count(expr), " parts make ", evaluate(expr));
    print(count(simplified), " parts make ", evaluate(simplified));
}
