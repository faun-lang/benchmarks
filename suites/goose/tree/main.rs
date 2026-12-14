// Tree: build a complete binary tree, a box for each node, and sum it eight times.
// Goose's bench/rust/tree_box.rs (Apache-2.0): see the suite's README for what differs.
// A pointer-linked binary tree: see bench/goose/tree.goose. `Option<Box<Node>>`
// children are the textbook Rust tree, and this is what the language points at
// first: an allocation per node, 24 bytes each, and a full recursive `Drop`
// walk before the process can exit. `Box::new` also builds the node in a stack
// temporary and memcpy-moves it to the heap, which Goose's construct-in-place
// push does not do.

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

struct TNode {
    v: i32,
    l: Option<Box<TNode>>,
    r: Option<Box<TNode>>,
}

fn build(depth: i64, seed: u64) -> Box<TNode> {
    let mut n = Box::new(TNode {
        v: xs_mod(seed, 1000) as i32,
        l: None,
        r: None,
    });
    if depth > 0 {
        n.l = Some(build(depth - 1, xs_next(seed)));
        n.r = Some(build(depth - 1, xs_next(seed + 1)));
    }
    n
}

// The pass index is folded into every node's contribution, so the eight passes
// are eight different computations; otherwise a backend that can see the walk
// is pure hoists it out of the loop (see bench/notes.md).
fn sum_tree(n: &TNode, p: i64) -> i64 {
    let mut s = (n.v as i64) ^ p;
    if let Some(l) = &n.l {
        s += sum_tree(l, p);
    }
    if let Some(r) = &n.r {
        s += sum_tree(r, p);
    }
    s
}

fn main() {
    let Some(depth) = std::env::args()
        .nth(1)
        .and_then(|n| n.parse::<i64>().ok())
        .filter(|&n| n >= 0)
    else {
        eprintln!("usage: tree SIZE");
        std::process::exit(2);
    };
    let root = build(depth, 12345);
    let count = (1i64 << (depth + 1)) - 1;
    let mut total: i64 = 0;
    for p in 0..PASSES {
        total += sum_tree(&root, p);
    }
    emit(count);
    emit(total);
}
