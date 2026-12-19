// The expression problem: three kinds of expression, three operations on them.

enum Expr {
    Number(u64),
    Add(Box<Expr>, Box<Expr>),
    Multiply(Box<Expr>, Box<Expr>),
}

use Expr::{Add, Multiply, Number};

fn count(expr: &Expr) -> usize {
    match expr {
        Number(_) => 1,
        Add(a, b) => 1 + count(a) + count(b),
        Multiply(a, b) => 1 + count(a) + count(b),
    }
}

fn evaluate(expr: &Expr) -> u64 {
    match expr {
        Number(n) => *n,
        Add(a, b) => evaluate(a).wrapping_add(evaluate(b)),
        Multiply(a, b) => evaluate(a).wrapping_mul(evaluate(b)),
    }
}

fn simplify(expr: &Expr) -> Expr {
    match expr {
        Number(n) => Number(*n),
        Add(a, b) => match (simplify(a), simplify(b)) {
            (Number(0), b) => b,
            (a, Number(0)) => a,
            (a, b) => Add(Box::new(a), Box::new(b)),
        },
        Multiply(a, b) => match (simplify(a), simplify(b)) {
            (Number(0), _) | (_, Number(0)) => Number(0),
            (Number(1), b) => b,
            (a, Number(1)) => a,
            (a, b) => Multiply(Box::new(a), Box::new(b)),
        },
    }
}

/// An expression `depth` deep, its shape and numbers picked by `seed`.
fn build(depth: u32, seed: u64) -> Expr {
    if depth == 0 {
        return Number((seed >> 33) % 4);
    }
    let left = Box::new(build(depth - 1, next(seed)));
    let right = Box::new(build(depth - 1, next(seed.wrapping_add(1))));
    if (seed >> 40) % 2 == 0 {
        Add(left, right)
    } else {
        Multiply(left, right)
    }
}

fn next(seed: u64) -> u64 {
    seed.wrapping_mul(6364136223846793005)
        .wrapping_add(1442695040888963407)
}

fn main() {
    let depth: u32 = std::env::args()
        .nth(1)
        .and_then(|depth| depth.parse().ok())
        .expect("usage: expression-problem DEPTH");
    let expr = build(depth, 1);
    let simple = simplify(&expr);
    println!("{} parts make {}", count(&expr), evaluate(&expr));
    println!("{} parts make {}", count(&simple), evaluate(&simple));
}
