// Deriv: differentiate x^x again and again, simplifying as it goes.

use std::rc::Rc;

enum Expr {
    Num(i64),
    X,
    Add(E, E),
    Mul(E, E),
    Pow(E, E),
    Ln(E),
}

// Expressions share their parts.
type E = Rc<Expr>;

use Expr::{Add, Ln, Mul, Num, Pow, X};

fn num(n: i64) -> E {
    Rc::new(Num(n))
}

fn add(f: &E, g: &E) -> E {
    match (&**f, &**g) {
        (Num(a), Num(b)) => num(a + b),
        (Num(0), _) => g.clone(),
        (_, Num(0)) => f.clone(),
        (_, Num(_)) => add(g, f),
        (Num(a), Add(h, k)) if let Num(b) = **h => add(&num(a + b), k),
        (_, Add(h, k)) if let Num(_) = **h => add(h, &add(f, k)),
        (Add(h, k), _) => add(h, &add(k, g)),
        _ => Rc::new(Add(f.clone(), g.clone())),
    }
}

fn mul(f: &E, g: &E) -> E {
    match (&**f, &**g) {
        (Num(a), Num(b)) => num(a * b),
        (Num(0), _) | (_, Num(0)) => num(0),
        (Num(1), _) => g.clone(),
        (_, Num(1)) => f.clone(),
        (_, Num(_)) => mul(g, f),
        (Num(a), Mul(h, k)) if let Num(b) = **h => mul(&num(a * b), k),
        (_, Mul(h, k)) if let Num(_) = **h => mul(h, &mul(f, k)),
        (Mul(h, k), _) => mul(h, &mul(k, g)),
        _ => Rc::new(Mul(f.clone(), g.clone())),
    }
}

fn pow(f: &E, g: &E) -> E {
    match **g {
        Num(0) => num(1),
        Num(1) => f.clone(),
        _ => Rc::new(Pow(f.clone(), g.clone())),
    }
}

fn derivative(e: &E) -> E {
    match &**e {
        Num(_) => num(0),
        X => num(1),
        Add(f, g) => add(&derivative(f), &derivative(g)),
        Mul(f, g) => add(&mul(f, &derivative(g)), &mul(g, &derivative(f))),
        Pow(f, g) => {
            let ln = Rc::new(Ln(f.clone()));
            let inner = add(
                &mul(&mul(g, &derivative(f)), &pow(f, &num(-1))),
                &mul(&ln, &derivative(g)),
            );
            mul(e, &inner)
        }
        Ln(f) => mul(&derivative(f), &pow(f, &num(-1))),
    }
}

fn leaves(e: &Expr) -> u64 {
    match e {
        Num(_) | X => 1,
        Add(f, g) | Mul(f, g) | Pow(f, g) => leaves(f) + leaves(g),
        Ln(f) => leaves(f),
    }
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(5);
    let x = Rc::new(X);
    let mut e = pow(&x, &x);
    for _ in 0..n {
        e = derivative(&e);
        println!("{}", leaves(&e));
    }
}
