// Tree: build a complete binary tree in one array, and sum it eight times.
// After Goose's bench/rust/tree_arena.rs (Apache-2.0), changed to take its size as an argument.

const PASSES: i64 = 8;

struct TNode {
    v: i32,
    l: u32,
    r: u32,
} // 0 = null: node 0 is a leaf sentinel slot

fn build(pool: &mut Vec<TNode>, depth: i64, seed: u64) -> u32 {
    if depth == 0 {
        pool.push(TNode {
            v: xs_mod(seed, 1000) as i32,
            l: 0,
            r: 0,
        });
        return pool.len() as u32 - 1;
    }
    let l = build(pool, depth - 1, xs_next(seed));
    let r = build(pool, depth - 1, xs_next(seed.wrapping_add(1)));
    pool.push(TNode {
        v: xs_mod(seed, 1000) as i32,
        l,
        r,
    });
    pool.len() as u32 - 1
}

fn sum_tree(pool: &[TNode], n: u32, p: i64) -> i64 {
    let t = &pool[n as usize];
    let mut s = (t.v as i64) ^ p;
    if t.l != 0 {
        s += sum_tree(pool, t.l, p);
    }
    if t.r != 0 {
        s += sum_tree(pool, t.r, p);
    }
    s
}

fn xs_next(x: u64) -> u64 {
    let mut v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

// Reduction into [0, k), as C's uint64_t modulo.
fn xs_mod(x: u64, k: i64) -> i64 {
    (x % k as u64) as i64
}

fn emit(v: i64) {
    println!("{}", v);
}

fn main() {
    let depth: i64 = std::env::args()
        .nth(1)
        .and_then(|size| size.parse().ok())
        .expect("usage: tree DEPTH");
    let mut pool: Vec<TNode> = Vec::with_capacity(1usize << (depth + 1));
    pool.push(TNode { v: 0, l: 0, r: 0 }); // Index 0 is the null sentinel.
    let root = build(&mut pool, depth, 12345);
    let count = pool.len() as i64 - 1;
    let mut total: i64 = 0;
    for p in 0..PASSES {
        total += sum_tree(&pool, root, p);
    }
    emit(count);
    emit(total);
}
