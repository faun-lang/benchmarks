// Rbtree: insert n keys into a red-black tree, then count the values that are true.
// A Rust translation of Koka's test/bench/koka/rbtree.kk (Apache-2.0), a box for
// each node, changed to take its size as an argument.

#[derive(Clone, Copy, PartialEq)]
enum Color {
    Red,
    Black,
}

enum Tree {
    Leaf,
    Node(Color, Box<Tree>, i32, bool, Box<Tree>),
}

use Color::{Black, Red};
use Tree::{Leaf, Node};

fn node(c: Color, l: Tree, k: i32, v: bool, r: Tree) -> Tree {
    Node(c, Box::new(l), k, v, Box::new(r))
}

fn is_red(t: &Tree) -> bool {
    matches!(t, Node(Red, ..))
}

fn balance_left(l: Tree, k: i32, v: bool, r: Tree) -> Tree {
    match l {
        Node(_, ll, ky, vy, ry) => match (*ll, *ry) {
            (Node(Red, lx, kx, vx, rx), ry) => node(
                Red,
                Node(Black, lx, kx, vx, rx),
                ky,
                vy,
                node(Black, ry, k, v, r),
            ),
            (ly, Node(Red, lx, kx, vx, rx)) => node(
                Red,
                Node(Black, Box::new(ly), ky, vy, lx),
                kx,
                vx,
                Node(Black, rx, k, v, Box::new(r)),
            ),
            (lx, rx) => node(Black, node(Red, lx, ky, vy, rx), k, v, r),
        },
        Leaf => Leaf,
    }
}

fn balance_right(l: Tree, k: i32, v: bool, r: Tree) -> Tree {
    match r {
        Node(_, lr, ky, vy, rr) => match (*lr, *rr) {
            (Node(Red, lx, kx, vx, rx), ry) => node(
                Red,
                Node(Black, Box::new(l), k, v, lx),
                kx,
                vx,
                Node(Black, rx, ky, vy, Box::new(ry)),
            ),
            (lx, Node(Red, ly, kz, vz, rz)) => node(
                Red,
                node(Black, l, k, v, lx),
                ky,
                vy,
                Node(Black, ly, kz, vz, rz),
            ),
            (lx, rx) => node(Black, l, k, v, node(Red, lx, ky, vy, rx)),
        },
        Leaf => Leaf,
    }
}

fn ins(t: Tree, k: i32, v: bool) -> Tree {
    match t {
        Node(Red, l, kx, vx, r) => {
            if k < kx {
                node(Red, ins(*l, k, v), kx, vx, *r)
            } else if k > kx {
                node(Red, *l, kx, vx, ins(*r, k, v))
            } else {
                Node(Red, l, k, v, r)
            }
        }
        Node(Black, l, kx, vx, r) => {
            if k < kx {
                if is_red(&l) {
                    balance_left(ins(*l, k, v), kx, vx, *r)
                } else {
                    node(Black, ins(*l, k, v), kx, vx, *r)
                }
            } else if k > kx {
                if is_red(&r) {
                    balance_right(*l, kx, vx, ins(*r, k, v))
                } else {
                    node(Black, *l, kx, vx, ins(*r, k, v))
                }
            } else {
                Node(Black, l, k, v, r)
            }
        }
        Leaf => node(Red, Leaf, k, v, Leaf),
    }
}

fn set_black(t: Tree) -> Tree {
    match t {
        Node(_, l, k, v, r) => Node(Black, l, k, v, r),
        Leaf => Leaf,
    }
}

fn insert(t: Tree, k: i32, v: bool) -> Tree {
    set_black(ins(t, k, v))
}

fn fold<A>(t: &Tree, b: A, f: &impl Fn(i32, bool, A) -> A) -> A {
    match t {
        Node(_, l, k, v, r) => fold(r, f(*k, *v, fold(l, b, f)), f),
        Leaf => b,
    }
}

fn make_tree(n: i32) -> Tree {
    let mut t = Leaf;
    for i in (0..n).rev() {
        t = insert(t, i, i % 10 == 0);
    }
    t
}

fn main() {
    let n: i32 = std::env::args()
        .nth(1)
        .and_then(|s| s.parse().ok())
        .unwrap_or_else(|| std::process::exit(2));
    let t = make_tree(n);
    let count = fold(&t, 0, &|_, v, r: i32| if v { r + 1 } else { r });
    println!("{count}");
}
