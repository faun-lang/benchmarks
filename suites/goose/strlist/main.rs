// String list: split a text into words that own their bytes, and scan them four times.
// Goose's bench/rust/strlist_owned.rs (Apache-2.0): see the suite's README for what differs.
// The same list, owning its strings: `Vec<String>`. This is the row that
// matches the Goose version's semantics -- a list that owns its bytes and can
// outlive the text it came from -- and it is what a Rust programmer reaches for
// the moment the list has to be stored, returned or sent anywhere. It costs one
// allocation per word and a 24-byte header per element, with no small-string
// optimisation to soften it, which is exactly the gap Goose's inline
// variable-size strings close.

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

const PASSES: i64 = 4;

fn main() {
    let Some(n) = std::env::args()
        .nth(1)
        .and_then(|n| n.parse::<i64>().ok())
        .filter(|&n| n >= 0)
    else {
        eprintln!("usage: strlist SIZE");
        std::process::exit(2);
    };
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
