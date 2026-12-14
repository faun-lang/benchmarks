// Binary trees: build, count and drop many trees in one array used again for each.
// After Goose's bench/rust/bintrees_arena.rs (Apache-2.0), changed to take its size as an argument.

const MINDEPTH: i64 = 4;

struct TNode {
    l: u32,
    r: u32,
} // 0 = null.

fn make(pool: &mut Vec<TNode>, depth: i64) -> u32 {
    if depth == 0 {
        pool.push(TNode { l: 0, r: 0 });
        return pool.len() as u32 - 1;
    }
    let l = make(pool, depth - 1);
    let r = make(pool, depth - 1);
    pool.push(TNode { l, r });
    pool.len() as u32 - 1
}

// The node count: a leaf counts 1.
fn check(pool: &[TNode], i: u32) -> i64 {
    let n = &pool[i as usize];
    if n.l == 0 || n.r == 0 {
        return 1;
    }
    1 + check(pool, n.l) + check(pool, n.r)
}

// Build, check, discard: the discard is the `clear()` the next tree starts with.
fn tree_check(pool: &mut Vec<TNode>, depth: i64) -> i64 {
    pool.clear();
    pool.push(TNode { l: 0, r: 0 }); // Index 0 is the null sentinel.
    let root = make(pool, depth);
    check(pool, root)
}

fn emit(v: i64) {
    println!("{}", v);
}

fn main() {
    let maxdepth: i64 = std::env::args()
        .nth(1)
        .and_then(|size| size.parse().ok())
        .expect("usage: bintrees MAXDEPTH");
    let mut pool: Vec<TNode> = Vec::new();
    emit(tree_check(&mut pool, maxdepth + 1)); // The stretch tree.
    let mut long: Vec<TNode> = Vec::new();
    long.push(TNode { l: 0, r: 0 });
    let lroot = make(&mut long, maxdepth);
    let mut d = MINDEPTH;
    while d <= maxdepth {
        let iters: i64 = 1 << (maxdepth - d + MINDEPTH);
        let mut sum: i64 = 0;
        for _ in 0..iters {
            sum += tree_check(&mut pool, d);
        }
        emit(iters);
        emit(d);
        emit(sum);
        d += 2;
    }
    emit(check(&long, lroot));
}
