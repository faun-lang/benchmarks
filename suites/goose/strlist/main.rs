// String list: split a text into words that own their bytes, and scan them four times.
// After Goose's bench/rust/strlist_owned.rs (Apache-2.0), changed to take its size as an argument.

const PASSES: i64 = 4;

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
        .expect("usage: strlist SIZE");
    let mut text = String::new();
    let mut r: u64 = 12345;
    for _ in 0..n {
        r = xs_next(r);
        let wl = 3 + xs_mod(r, 18);
        for _ in 0..wl {
            r = xs_next(r);
            text.push((b'a' + xs_mod(r, 26) as u8) as char);
        }
        text.push(' ');
    }
    let words: Vec<String> = text.split_whitespace().map(String::from).collect();
    let mut total: i64 = 0;
    for _ in 0..PASSES {
        for w in &words {
            let b = w.as_bytes();
            total += b.len() as i64 + b[0] as i64 + b[b.len() - 1] as i64;
        }
    }
    emit(words.len() as i64);
    emit(total);
}
