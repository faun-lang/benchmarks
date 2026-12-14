// Cfold: n times, build a sum of 2^16 leaves, reassociate it to the right and fold
// its constants, and add up its value before and after.
// A Rust translation of Koka's test/bench/koka/cfold.kk (Apache-2.0), changed to do
// the work of its `test`, n times at depth 16, n given as an argument. Round i
// starts the leaves' numbers from i where upstream starts from 1, and the two
// values are summed over the rounds and printed as `main` prints them. Trees share their parts through `Rc`, and
// the variable, which is never read, has no name.

use std::rc::Rc;

enum Expr {
    Var,
    Val(i64),
    Add(E, E),
    Mul(E, E),
}

type E = Rc<Expr>;

use Expr::{Add, Mul, Val, Var};

fn mk_expr(n: i64, v: i64) -> E {
    if n == 0 {
        Rc::new(if v == 0 { Var } else { Val(v) })
    } else {
        Rc::new(Add(mk_expr(n - 1, v + 1), mk_expr(n - 1, (v - 1).max(0))))
    }
}

fn append_add(e0: &E, e3: &E) -> E {
    match &**e0 {
        Add(e1, e2) => Rc::new(Add(e1.clone(), append_add(e2, e3))),
        _ => Rc::new(Add(e0.clone(), e3.clone())),
    }
}

fn append_mul(e0: &E, e3: &E) -> E {
    match &**e0 {
        Mul(e1, e2) => Rc::new(Mul(e1.clone(), append_mul(e2, e3))),
        _ => Rc::new(Mul(e0.clone(), e3.clone())),
    }
}

fn reassoc(e: &E) -> E {
    match &**e {
        Add(e1, e2) => append_add(&reassoc(e1), &reassoc(e2)),
        Mul(e1, e2) => append_mul(&reassoc(e1), &reassoc(e2)),
        _ => e.clone(),
    }
}

fn cfold(e: &E) -> E {
    match &**e {
        Add(e1, e2) => {
            let (e1, e2) = (cfold(e1), cfold(e2));
            if let Val(a) = *e1 {
                match &*e2 {
                    Val(b) => return Rc::new(Val(a + b)),
                    Add(f, b) if let Val(b) = **b => {
                        return Rc::new(Add(Rc::new(Val(a + b)), f.clone()));
                    }
                    Add(b, f) if let Val(b) = **b => {
                        return Rc::new(Add(Rc::new(Val(a + b)), f.clone()));
                    }
                    _ => {}
                }
            }
            Rc::new(Add(e1, e2))
        }
        Mul(e1, e2) => {
            let (e1, e2) = (cfold(e1), cfold(e2));
            if let Val(a) = *e1 {
                match &*e2 {
                    Val(b) => return Rc::new(Val(a * b)),
                    Mul(f, b) if let Val(b) = **b => {
                        return Rc::new(Mul(Rc::new(Val(a * b)), f.clone()));
                    }
                    Mul(b, f) if let Val(b) = **b => {
                        return Rc::new(Mul(Rc::new(Val(a * b)), f.clone()));
                    }
                    _ => {}
                }
            }
            Rc::new(Mul(e1, e2))
        }
        _ => e.clone(),
    }
}

fn eval(e: &E) -> i64 {
    match &**e {
        Var => 0,
        Val(v) => *v,
        Add(l, r) => eval(l) + eval(r),
        Mul(l, r) => eval(l) * eval(r),
    }
}

fn main() {
    let n: i64 = std::env::args()
        .nth(1)
        .and_then(|s| s.parse().ok())
        .unwrap_or_else(|| std::process::exit(2));
    let (mut v1, mut v2) = (0, 0);
    for i in 1..=n {
        let e = mk_expr(16, i);
        v1 += eval(&e);
        v2 += eval(&cfold(&reassoc(&e)));
    }
    println!("{v1}");
    println!("{v2}");
}
