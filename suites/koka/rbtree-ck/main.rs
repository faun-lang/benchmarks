// Rbtree-ck: insert n keys into a persistent red-black tree, keeping every fifth
// version, then count the values that are true in the last.
// A Rust translation of Koka's test/bench/koka/rbtree-ck.kk (Apache-2.0), changed to
// take its size as an argument. Nodes are shared between versions through `Rc`.

use std::rc::Rc;

#[derive(Clone, Copy, PartialEq)]
enum Color {
    Red,
    Black,
}

use Color::{Black, Red};

struct Node {
    color: Color,
    left: Tree,
    key: i64,
    value: bool,
    right: Tree,
}

type Tree = Option<Rc<Node>>;

fn node(color: Color, left: Tree, key: i64, value: bool, right: Tree) -> Tree {
    Some(Rc::new(Node {
        color,
        left,
        key,
        value,
        right,
    }))
}

fn fold<A>(t: &Tree, acc: A, f: &impl Fn(i64, bool, A) -> A) -> A {
    match t {
        None => acc,
        Some(n) => fold(&n.right, f(n.key, n.value, fold(&n.left, acc, f)), f),
    }
}

fn is_red(t: &Tree) -> bool {
    matches!(t, Some(n) if n.color == Red)
}

fn balance1(kv: i64, vv: bool, t: Tree, s: Tree) -> Tree {
    let Some(s) = s else { return None };
    match (&s.left, &s.right) {
        (Some(l), r2) if l.color == Red => node(
            Red,
            node(Black, l.left.clone(), l.key, l.value, l.right.clone()),
            s.key,
            s.value,
            node(Black, r2.clone(), kv, vv, t),
        ),
        (l1, Some(r)) if r.color == Red => node(
            Red,
            node(Black, l1.clone(), s.key, s.value, r.left.clone()),
            r.key,
            r.value,
            node(Black, r.right.clone(), kv, vv, t),
        ),
        (l, r) => node(
            Black,
            node(Red, l.clone(), s.key, s.value, r.clone()),
            kv,
            vv,
            t,
        ),
    }
}

fn balance2(t: Tree, kv: i64, vv: bool, s: Tree) -> Tree {
    let Some(s) = s else { return None };
    match (&s.left, &s.right) {
        (Some(l), r2) if l.color == Red => node(
            Red,
            node(Black, t, kv, vv, l.left.clone()),
            l.key,
            l.value,
            node(Black, l.right.clone(), s.key, s.value, r2.clone()),
        ),
        (l1, Some(r)) if r.color == Red => node(
            Red,
            node(Black, t, kv, vv, l1.clone()),
            s.key,
            s.value,
            node(Black, r.left.clone(), r.key, r.value, r.right.clone()),
        ),
        (l, r) => node(
            Black,
            t,
            kv,
            vv,
            node(Red, l.clone(), s.key, s.value, r.clone()),
        ),
    }
}

fn ins(t: &Tree, kx: i64, vx: bool) -> Tree {
    let Some(n) = t else {
        return node(Red, None, kx, vx, None);
    };
    let (l, ky, vy, r) = (&n.left, n.key, n.value, &n.right);
    if n.color == Red {
        if kx < ky {
            node(Red, ins(l, kx, vx), ky, vy, r.clone())
        } else if kx == ky {
            node(Red, l.clone(), kx, vx, r.clone())
        } else {
            node(Red, l.clone(), ky, vy, ins(r, kx, vx))
        }
    } else if kx < ky {
        if is_red(l) {
            balance1(ky, vy, r.clone(), ins(l, kx, vx))
        } else {
            node(Black, ins(l, kx, vx), ky, vy, r.clone())
        }
    } else if kx == ky {
        node(Black, l.clone(), kx, vx, r.clone())
    } else if is_red(r) {
        balance2(l.clone(), ky, vy, ins(r, kx, vx))
    } else {
        node(Black, l.clone(), ky, vy, ins(r, kx, vx))
    }
}

fn set_black(t: Tree) -> Tree {
    match t {
        Some(n) => node(Black, n.left.clone(), n.key, n.value, n.right.clone()),
        None => None,
    }
}

fn insert(t: &Tree, k: i64, v: bool) -> Tree {
    if is_red(t) {
        set_black(ins(t, k, v))
    } else {
        ins(t, k, v)
    }
}

fn make_trees(freq: i64, n: i64) -> Vec<Tree> {
    let mut t: Tree = None;
    let mut acc = Vec::new();
    for n in (1..=n).rev() {
        t = insert(&t, n, n % 10 == 0);
        if n % freq == 0 {
            acc.push(t.clone());
        }
    }
    acc.push(t);
    acc
}

fn main() {
    let n: i64 = std::env::args()
        .nth(1)
        .and_then(|s| s.parse().ok())
        .unwrap_or_else(|| std::process::exit(2));
    let trees = make_trees(5, n);
    let last = trees.last().unwrap();
    let count = fold(last, 0, &|_, v, r: i64| if v { r + 1 } else { r });
    println!("{count}");
}
