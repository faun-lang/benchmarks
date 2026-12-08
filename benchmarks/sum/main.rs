// Sum: build a flat array of numbers, and scan it eight times.
// After Goose's bench/rust/sum.rs (Apache-2.0), changed to take its size as an argument.

const PASSES: i64 = 8;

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
        .expect("usage: sum SIZE");
    let mut r: u64 = 12345;
    let data: Vec<i32> = (0..n)
        .map(|_| {
            r = xs_next(r);
            xs_mod(r, 1000) as i32
        })
        .collect();
    let mut total: i64 = 0;
    for p in 0..PASSES {
        // The `^ p` keeps the passes from collapsing into one multiply.
        for &x in &data {
            total += (x as i64) ^ p;
        }
    }
    emit(data.len() as i64);
    emit(total);
}
