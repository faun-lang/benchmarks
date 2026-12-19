// Cfold: n times, build a sum of 2^16 leaves, reassociate it to the right and fold
// its constants, and add up its value before and after.
// After Koka's test/bench/koka/cfold.kk (Apache-2.0), doing the work of its `test`,
// n times at depth 16, n given as an argument. Round i starts the leaves' numbers
// from i, and the two values are summed over the rounds. Trees share their parts,
// and the variable, which is never read, has no name.
import std;
import os;

// A node names its parts by their places in the round's array of nodes.
enum Expr {
    Var,
    Val { v: i64 },
    Add { a: i32, b: i32 },
    Mul { a: i32, b: i32 },
}

fn new(nodes: Expr[>..]&, e: Expr) -> i32 {
    nodes.push(e);
    return (nodes.len - 1) as i32;
}

recursive fn mk_expr(nodes: Expr[>..]&, n: i64, v: i64) -> i32 {
    if n == 0 {
        if v == 0 { return new(nodes, Expr.Var); }
        return new(nodes, Expr.Val { v: v });
    }
    let a = mk_expr(nodes, n - 1, v + 1);
    let b = mk_expr(nodes, n - 1, max(v - 1, 0));
    return new(nodes, Expr.Add { a: a, b: b });
}

recursive fn append_add(nodes: Expr[>..]&, e0: i32, e3: i32) -> i32 {
    match nodes[e0] {
        Add x => {
            let rest = append_add(nodes, x.b, e3);
            new(nodes, Expr.Add { a: x.a, b: rest })
        },
        _ => new(nodes, Expr.Add { a: e0, b: e3 }),
    }
}

recursive fn append_mul(nodes: Expr[>..]&, e0: i32, e3: i32) -> i32 {
    match nodes[e0] {
        Mul x => {
            let rest = append_mul(nodes, x.b, e3);
            new(nodes, Expr.Mul { a: x.a, b: rest })
        },
        _ => new(nodes, Expr.Mul { a: e0, b: e3 }),
    }
}

recursive fn reassoc(nodes: Expr[>..]&, e: i32) -> i32 {
    match nodes[e] {
        Add x => {
            let a = reassoc(nodes, x.a);
            let b = reassoc(nodes, x.b);
            append_add(nodes, a, b)
        },
        Mul x => {
            let a = reassoc(nodes, x.a);
            let b = reassoc(nodes, x.b);
            append_mul(nodes, a, b)
        },
        _ => e,
    }
}

// The number a node is, and whether it is one.
fn number(nodes: Expr[>..]&, e: i32) -> i64, bool {
    match nodes[e] {
        Val x => { return x.v, true; },
        _ => { return 0, false; },
    }
}

recursive fn cfold(nodes: Expr[>..]&, e: i32) -> i32 {
    match nodes[e] {
        Add x => {
            let e1 = cfold(nodes, x.a);
            let e2 = cfold(nodes, x.b);
            let a, a_is = number(nodes, e1);
            if a_is {
                match nodes[e2] {
                    Val y => { return new(nodes, Expr.Val { v: a + y.v }); },
                    Add y => {
                        let b, b_is = number(nodes, y.b);
                        if b_is {
                            let sum = new(nodes, Expr.Val { v: a + b });
                            return new(nodes, Expr.Add { a: sum, b: y.a });
                        }
                        let c, c_is = number(nodes, y.a);
                        if c_is {
                            let sum = new(nodes, Expr.Val { v: a + c });
                            return new(nodes, Expr.Add { a: sum, b: y.b });
                        }
                    },
                    _ => {},
                }
            }
            new(nodes, Expr.Add { a: e1, b: e2 })
        },
        Mul x => {
            let e1 = cfold(nodes, x.a);
            let e2 = cfold(nodes, x.b);
            let a, a_is = number(nodes, e1);
            if a_is {
                match nodes[e2] {
                    Val y => { return new(nodes, Expr.Val { v: a * y.v }); },
                    Mul y => {
                        let b, b_is = number(nodes, y.b);
                        if b_is {
                            let product = new(nodes, Expr.Val { v: a * b });
                            return new(nodes, Expr.Mul { a: product, b: y.a });
                        }
                        let c, c_is = number(nodes, y.a);
                        if c_is {
                            let product = new(nodes, Expr.Val { v: a * c });
                            return new(nodes, Expr.Mul { a: product, b: y.b });
                        }
                    },
                    _ => {},
                }
            }
            new(nodes, Expr.Mul { a: e1, b: e2 })
        },
        _ => e,
    }
}

recursive fn eval(nodes: Expr[>..]&, e: i32) -> i64 {
    match nodes[e] {
        Var => 0,
        Val x => x.v,
        Add x => eval(nodes, x.a) + eval(nodes, x.b),
        Mul x => eval(nodes, x.a) * eval(nodes, x.b),
    }
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: cfold N"); }
    let n, ok = parse_int(given[1]);
    guard ok else { abort("usage: cfold N"); }
    var v1 = 0;
    var v2 = 0;
    for i in 1..n + 1 {
        // Each round's nodes are an array of its own, gone at its end.
        var nodes: Expr[>..] = [];
        let e = mk_expr(nodes, 16, i);
        v1 += eval(nodes, e);
        let folded = cfold(nodes, reassoc(nodes, e));
        v2 += eval(nodes, folded);
    }
    print(v1);
    print(v2);
}
