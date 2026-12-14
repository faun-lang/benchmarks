// Words: make a text of N words, and count how often each occurs in a
// HashMap keyed by slices of the text.
// Goose's bench/rust/words_hashmap.rs (Apache-2.0): see the suite's README for what differs.
// Word frequency counting: see bench/goose/words.goose. `HashMap<&str, i32>`
// with `entry().or_insert()` is the Rust answer, and the keys borrow the text
// with no copy -- the idiomatic Rust row gets for free what the idiomatic C++
// row has to be talked out of. What it does pay for is std's default hasher:
// SipHash-1-3 is keyed and DoS-resistant by policy, which is the right default
// for a general map and the wrong one for counting words in a local buffer.

use std::collections::HashMap;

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

const MAXW: usize = 20;

fn main() {
    let Some(n) = std::env::args()
        .nth(1)
        .and_then(|n| n.parse::<i64>().ok())
        .filter(|&n| n >= 0)
    else {
        eprintln!("usage: words SIZE");
        std::process::exit(2);
    };
    let vocab = n / 10 + 16;
    let mut r: u64 = 12345;
    // A vocabulary of words, indexed randomly to build the text.
    let mut dict: Vec<String> = Vec::with_capacity(vocab as usize);
    for _ in 0..vocab {
        let mut w = String::with_capacity(MAXW);
        r = xs_next(r);
        let len = 3 + xs_mod(r, 12);
        for _ in 0..len {
            r = xs_next(r);
            w.push((b'a' + xs_mod(r, 26) as u8) as char);
        }
        dict.push(w);
    }
    // A text of N words drawn with a skew towards the front of the vocabulary.
    let mut text = String::new();
    for _ in 0..n {
        r = xs_next(r);
        let a = xs_mod(r, vocab);
        text.push_str(&dict[((a * a) / vocab) as usize]);
        text.push(' ');
    }
    let words: Vec<&str> = text.split_whitespace().collect();

    let mut map: HashMap<&str, i32> = HashMap::new();
    for w in &words {
        *map.entry(w).or_insert(0) += 1;
    }
    let distinct = map.len() as i64;
    let mut total: i64 = 0;
    for (k, c) in &map {
        total += *c as i64 * (k.len() as i64 + k.as_bytes()[0] as i64);
    }
    emit(words.len() as i64);
    emit(distinct);
    emit(total);
}
