// Interpreter: build an expression tree, a box for each node, and evaluate it eight times.
// Goose's bench/rust/interp_box.rs (Apache-2.0): see the suite's README for what differs.
// Expression-tree evaluation: see bench/goose/interp.goose. `enum` plus `Box`
// plus `match` is the canonical Rust AST, and it is genuinely better than the
// C++ virtual/unique_ptr shape it replaces: the tag is a byte, there is no
// vtable pointer, and the match arms inline. What it still pays is one
// allocation per node and a node sized for the largest variant -- two `Box`es --
// even for a leaf that holds one i32.

fn xs_next(x: u64) -> u64 {
    let mut v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

// Reduction into [0, k), as C's uint64_t modulo; the result fits an i64.
fn xs_mod(x: u64, k: i64) -> i64 {
    (x % k as u64) as i64
}

// Matches goose's print(i64) and bench.h's emit(): decimal, one per line.
fn emit(v: i64) {
    println!("{}", v);
}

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

fn main() {
    let Some(depth) = std::env::args()
        .nth(1)
        .and_then(|n| n.parse::<i64>().ok())
        .filter(|&n| n >= 0)
    else {
        eprintln!("usage: interp SIZE");
        std::process::exit(2);
    };
    let mut count: i64 = 0;
    let root = build(&mut count, depth, 12345);
    let mut total: i64 = 0;
    for p in 0..PASSES {
        total = (total + eval(&root, p)) % M;
    }
    emit(count);
    emit(total);
}
