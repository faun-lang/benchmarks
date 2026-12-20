// Deriv: differentiate x^x again and again, simplifying as it goes.
import std;
import os;

// A node names its parts by their places in `exprs`.
enum Expr {
    Num { n: i64 },
    X,
    Add { f: i32, g: i32 },
    Mul { f: i32, g: i32 },
    Pow { f: i32, g: i32 },
    Ln { f: i32 },
}

// Every expression's nodes, which later ones share.
var exprs: Expr[>..] = [];

fn make(e: Expr) -> i32 {
    exprs.push(e);
    return (exprs.len - 1) as i32;
}

fn num(n: i64) -> i32 { make(Expr.Num { n: n }) }

// The number an expression is, and whether it is one.
fn number(e: i32) -> i64, bool {
    match exprs[e] {
        Num x => { return x.n, true; },
        _ => { return 0, false; },
    }
}

fn is(e: i32, n: i64) -> bool {
    let m, is_number = number(e);
    return is_number && m == n;
}

recursive fn add(f: i32, g: i32) -> i32 {
    let a, f_is_number = number(f);
    let b, g_is_number = number(g);
    if f_is_number && g_is_number { return num(a + b); }
    if f_is_number && a == 0 { return g; }
    if g_is_number && b == 0 { return f; }
    if g_is_number { return add(g, f); }
    match exprs[g] {
        Add h => {
            let c, h_is_number = number(h.f);
            if h_is_number && f_is_number { return add(num(a + c), h.g); }
            if h_is_number { return add(h.f, add(f, h.g)); }
        },
        _ => {},
    }
    match exprs[f] {
        Add h => { return add(h.f, add(h.g, g)); },
        _ => {},
    }
    return make(Expr.Add { f: f, g: g });
}

recursive fn mul(f: i32, g: i32) -> i32 {
    let a, f_is_number = number(f);
    let b, g_is_number = number(g);
    if f_is_number && g_is_number { return num(a * b); }
    if (f_is_number && a == 0) || (g_is_number && b == 0) { return num(0); }
    if f_is_number && a == 1 { return g; }
    if g_is_number && b == 1 { return f; }
    if g_is_number { return mul(g, f); }
    match exprs[g] {
        Mul h => {
            let c, h_is_number = number(h.f);
            if h_is_number && f_is_number { return mul(num(a * c), h.g); }
            if h_is_number { return mul(h.f, mul(f, h.g)); }
        },
        _ => {},
    }
    match exprs[f] {
        Mul h => { return mul(h.f, mul(h.g, g)); },
        _ => {},
    }
    return make(Expr.Mul { f: f, g: g });
}

fn pow(f: i32, g: i32) -> i32 {
    if is(g, 0) { return num(1); }
    if is(g, 1) { return f; }
    return make(Expr.Pow { f: f, g: g });
}

recursive fn derivative(e: i32) -> i32 {
    match exprs[e] {
        Num => num(0),
        X => num(1),
        Add p => add(derivative(p.f), derivative(p.g)),
        Mul p => add(mul(p.f, derivative(p.g)), mul(p.g, derivative(p.f))),
        Pow p => mul(e, add(mul(mul(p.g, derivative(p.f)), pow(p.f, num(-1))),
                            mul(make(Expr.Ln { f: p.f }), derivative(p.g)))),
        Ln p => mul(derivative(p.f), pow(p.f, num(-1))),
    }
}

recursive fn leaves(e: i32) -> i64 {
    match exprs[e] {
        Num, X => 1,
        Add p => leaves(p.f) + leaves(p.g),
        Mul p => leaves(p.f) + leaves(p.g),
        Pow p => leaves(p.f) + leaves(p.g),
        Ln p => leaves(p.f),
    }
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: deriv N"); }
    let x = make(Expr.X);
    var e = pow(x, x);
    for i in n {
        e = derivative(e);
        print(leaves(e));
    }
}
