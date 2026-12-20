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
        Add(a, b) | Multiply(a, b) => 1 + count(a) + count(b),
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
            (Number(0), e) | (e, Number(0)) => e,
            (a, b) => Add(Box::new(a), Box::new(b)),
        },
        Multiply(a, b) => match (simplify(a), simplify(b)) {
            (Number(0), _) | (_, Number(0)) => Number(0),
            (Number(1), e) | (e, Number(1)) => e,
            (a, b) => Multiply(Box::new(a), Box::new(b)),
        },
    }
}

fn next(seed: u64) -> u64 {
    seed.wrapping_mul(6364136223846793005)
        .wrapping_add(1442695040888963407)
}

fn build(depth: u32, seed: u64) -> Expr {
    if depth == 0 {
        return Number((seed >> 33) % 4);
    }
    let a = Box::new(build(depth - 1, next(seed)));
    let b = Box::new(build(depth - 1, next(seed.wrapping_add(1))));
    if (seed >> 40) % 2 == 0 {
        Add(a, b)
    } else {
        Multiply(a, b)
    }
}

fn main() {
    let depth = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1);
    let expr = build(depth, 1);
    let simple = simplify(&expr);
    println!("{} parts make {}", count(&expr), evaluate(&expr));
    println!("{} parts make {}", count(&simple), evaluate(&simple));
}
