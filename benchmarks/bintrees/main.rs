// Binary trees: build, count and drop many trees, a box for each node.
// After Goose's bench/rust/bintrees_box.rs (Apache-2.0), changed to take its size as an argument.

const MINDEPTH: i64 = 4;

struct TNode {
    l: Option<Box<TNode>>,
    r: Option<Box<TNode>>,
}

fn make(depth: i64) -> Box<TNode> {
    if depth == 0 {
        return Box::new(TNode { l: None, r: None });
    }
    let l = make(depth - 1);
    let r = make(depth - 1);
    Box::new(TNode {
        l: Some(l),
        r: Some(r),
    })
}

// The node count: a leaf counts 1.
fn check(n: &TNode) -> i64 {
    match (&n.l, &n.r) {
        (Some(l), Some(r)) => 1 + check(l) + check(r),
        _ => 1,
    }
}

// Build, check, discard: the tree is a local, so the discard is a recursive drop.
fn tree_check(depth: i64) -> i64 {
    let root = make(depth);
    check(&root)
}

fn emit(v: i64) {
    println!("{}", v);
}

fn main() {
    let maxdepth: i64 = std::env::args()
        .nth(1)
        .and_then(|size| size.parse().ok())
        .expect("usage: bintrees MAXDEPTH");
    emit(tree_check(maxdepth + 1)); // The stretch tree.
    let long = make(maxdepth);
    let mut d = MINDEPTH;
    while d <= maxdepth {
        let iters: i64 = 1 << (maxdepth - d + MINDEPTH);
        let mut sum: i64 = 0;
        for _ in 0..iters {
            sum += tree_check(d);
        }
        emit(iters);
        emit(d);
        emit(sum);
        d += 2;
    }
    emit(check(&long));
}
