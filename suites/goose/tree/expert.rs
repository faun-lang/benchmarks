// Tree: build a complete binary tree in one array, and sum it eight times.
// Goose's bench/rust/tree_arena.rs (Apache-2.0): see the suite's README for what differs.
// The same tree in one arena with u32 child indices, exactly reserved: no
// per-node allocation and no teardown. This is the shape the Rust community
// recommends for anything pointer-heavy, because the borrow checker will not
// let a node hold a reference into the vector that owns it. It reaches the same
// place Goose does, but the links are indices rather than typed references:
// nothing stops index 7 of this pool being used against a different pool, and
// the type no longer says what it points at.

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
    let r = build(pool, depth - 1, xs_next(seed + 1));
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

fn main() {
    let Some(depth) = std::env::args()
        .nth(1)
        .and_then(|n| n.parse::<i64>().ok())
        .filter(|&n| n >= 0)
    else {
        eprintln!("usage: tree SIZE");
        std::process::exit(2);
    };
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
