// Interpreter: build an expression tree, a box for each node, and evaluate it eight times.
// After Goose's bench/rust/interp_box.rs (Apache-2.0), changed to take its size as an argument.

const PASSES: i64 = 8;
const M: i64 = 1000003; // Keeps every value in range: no overflow.

enum Expr {
    Num(i32),
    Add(Box<Expr>, Box<Expr>),
    Mul(Box<Expr>, Box<Expr>),
    Neg(Box<Expr>),
}

fn build(count: &mut i64, depth: i64, seed: u64) -> Box<Expr> {
    let s = xs_next(seed);
    *count += 1;
    if depth == 0 {
        return Box::new(Expr::Num(xs_mod(s, 1000) as i32));
    }
    let k = xs_mod(s, 8);
    if k < 1 {
        return Box::new(Expr::Neg(build(count, depth - 1, s)));
    }
    let a = build(count, depth - 1, s);
    let b = build(count, depth - 1, xs_next(s));
    if k < 5 {
        Box::new(Expr::Add(a, b))
    } else {
        Box::new(Expr::Mul(a, b))
    }
}

// The pass index enters at the leaves so the eight evaluations differ.
fn eval(e: &Expr, p: i64) -> i64 {
    match e {
        Expr::Num(v) => (*v as i64 + p) % M,
        Expr::Add(l, r) => (eval(l, p) + eval(r, p)) % M,
        Expr::Mul(l, r) => (eval(l, p) * eval(r, p)) % M,
        Expr::Neg(o) => (M - eval(o, p)) % M,
    }
}

fn xs_next(x: u64) -> u64 {
    let mut v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

// Reduction into [0, k), as C's uint64_t modulo.
fn xs_mod(x: u64, k: i64) -> i64 {
    (x % k as u64) as i64
}

fn emit(v: i64) {
    println!("{}", v);
}

fn main() {
    let depth: i64 = std::env::args()
        .nth(1)
        .and_then(|size| size.parse().ok())
        .expect("usage: interp DEPTH");
    let mut count: i64 = 0;
    let root = build(&mut count, depth, 12345);
    let mut total: i64 = 0;
    for p in 0..PASSES {
        total = (total + eval(&root, p)) % M;
    }
    emit(count);
    emit(total);
}
