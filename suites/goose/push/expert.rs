// Push: push records onto an array reserved for them, keeping the place of every 64th.
// After Goose's bench/rust/push.rs (Apache-2.0), changed to take its size as an argument.

struct Item {
    key: i32,
    val: i32,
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
    let n: i64 = std::env::args()
        .nth(1)
        .and_then(|size| size.parse().ok())
        .expect("usage: push SIZE");
    let mut items: Vec<Item> = Vec::with_capacity(n as usize);
    let mut marks: Vec<usize> = Vec::new();
    let mut r: u64 = 12345;
    for i in 0..n {
        r = xs_next(r);
        items.push(Item {
            key: xs_mod(r, 1000000) as i32,
            val: (i % 97) as i32,
        });
        if i % 64 == 0 {
            marks.push(items.len() - 1);
        }
    }
    let mut total: i64 = 0;
    for it in &items {
        total += it.key as i64;
    }
    let mut mt: i64 = 0;
    for &m in &marks {
        mt += items[m].val as i64;
    }
    emit(items.len() as i64);
    emit(marks.len() as i64);
    emit(total);
    emit(mt);
}
