// Words: make a text of N words, and count how often each occurs in a
// HashMap keyed by slices of the text.
// After Goose's bench/rust/words_hashmap.rs (Apache-2.0), changed to take its
// size as an argument.

use std::collections::HashMap;

const MAXW: usize = 20;

fn xs_next(x: u64) -> u64 {
    let mut v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

fn xs_mod(x: u64, k: i64) -> i64 {
    (x % k as u64) as i64
}

fn main() {
    let n: i64 = std::env::args()
        .nth(1)
        .and_then(|size| size.parse().ok())
        .expect("usage: words WORDS");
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
    // A text of n words drawn with a skew towards the front of the vocabulary.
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
    println!("{}", words.len() as i64);
    println!("{}", distinct);
    println!("{}", total);
}
