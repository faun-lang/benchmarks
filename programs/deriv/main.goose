// Deriv: differentiate x^x n times, simplifying as it goes, and count the leaves
// of each derivative.
// After Koka's test/bench/koka/deriv.kk (Apache-2.0), taking the number of
// derivatives as an argument. Derivatives share their parts.
import std;
import os;

// A node names its parts by their places in `exprs`.
enum Expr {
    Val { n: i64 },
    Var { name: u8[..8] },
    Add { a: i32, b: i32 },
    Mul { a: i32, b: i32 },
    Pow { a: i32, b: i32 },
    Ln { a: i32 },
}

// Every expression's nodes, which later ones share, and which are never freed.
var exprs: Expr[>..] = [];

fn new(e: Expr) -> i32 {
    exprs.push(e);
    return (exprs.len - 1) as i32;
}

fn val(n: i64) -> i32 { new(Expr.Val { n: n }) }

// The number an expression is, and whether it is one.
fn number(e: i32) -> i64, bool {
    match exprs[e] {
        Val x => { return x.n, true; },
        _ => { return 0, false; },
    }
}

fn is(e: i32, n: i64) -> bool {
    let m, is_number = number(e);
    return is_number && m == n;
}

// `a` to the `b`th. A power of two numbers never arises here; a negative one
// would give 0.
fn pown(a: i64, b: i64) -> i64 {
    if b < 0 { return 0; }
    var p = 1;
    for i in b { p *= a; }
    return p;
}

recursive fn add(n0: i32, m0: i32) -> i32 {
    let n, n_is = number(n0);
    let m, m_is = number(m0);
    if n_is && m_is { return val(n + m); }
    if n_is && n == 0 { return m0; }
    if m_is && m == 0 { return n0; }
    if m_is { return add(m0, n0); }
    match exprs[m0] {
        Add y => {
            let l, l_is = number(y.a);
            if l_is && n_is { return add(val(n + l), y.b); }
            if l_is { return add(y.a, add(n0, y.b)); }
        },
        _ => {},
    }
    match exprs[n0] {
        Add x => { return add(x.a, add(x.b, m0)); },
        _ => {},
    }
    return new(Expr.Add { a: n0, b: m0 });
}

recursive fn mul(n0: i32, m0: i32) -> i32 {
    let n, n_is = number(n0);
    let m, m_is = number(m0);
    if n_is && m_is { return val(n * m); }
    if (n_is && n == 0) || (m_is && m == 0) { return val(0); }
    if n_is && n == 1 { return m0; }
    if m_is && m == 1 { return n0; }
    if m_is { return mul(m0, n0); }
    match exprs[m0] {
        Mul y => {
            let l, l_is = number(y.a);
            if l_is && n_is { return mul(val(n * l), y.b); }
            if l_is { return mul(y.a, mul(n0, y.b)); }
        },
        _ => {},
    }
    match exprs[n0] {
        Mul x => { return mul(x.a, mul(x.b, m0)); },
        _ => {},
    }
    return new(Expr.Mul { a: n0, b: m0 });
}

fn powr(m0: i32, n0: i32) -> i32 {
    let m, m_is = number(m0);
    let n, n_is = number(n0);
    if m_is && n_is { return val(pown(m, n)); }
    if n_is && n == 0 { return val(1); }
    if n_is && n == 1 { return m0; }
    if m_is && m == 0 { return val(0); }
    return new(Expr.Pow { a: m0, b: n0 });
}

fn ln(n: i32) -> i32 {
    if is(n, 1) { return val(0); }
    return new(Expr.Ln { a: n });
}

recursive fn d(x: const u8[:], e: i32) -> i32 {
    match exprs[e] {
        Val => val(0),
        Var y => val(if y.name == x { 1 } else { 0 }),
        Add y => add(d(x, y.a), d(x, y.b)),
        Mul y => add(mul(y.a, d(x, y.b)), mul(y.b, d(x, y.a))),
        Pow y => mul(powr(y.a, y.b),
                      add(mul(mul(y.b, d(x, y.a)), powr(y.a, val(-1))),
                          mul(ln(y.a), d(x, y.b)))),
        Ln y => mul(d(x, y.a), powr(y.a, val(-1))),
    }
}

recursive fn count(e: i32) -> i64 {
    match exprs[e] {
        Val, Var => 1,
        Add y => count(y.a) + count(y.b),
        Mul y => count(y.a) + count(y.b),
        Pow y => count(y.a) + count(y.b),
        Ln y => count(y.a),
    }
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: deriv N"); }
    let n, ok = parse_int(given[1]);
    guard ok else { abort("usage: deriv N"); }
    let x = new(Expr.Var { name: "x" });
    var e = powr(x, x);
    var out: u8[>..] = [];
    for i in n {
        e = d("x", e);
        format(out, i + 1, " count: ", count(e), "\n");
    }
    out.append("done\n");
    write_stdout(out);
}
