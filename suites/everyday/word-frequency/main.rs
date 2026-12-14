// Word frequency: count the words of a text, and print the most frequent.

use std::cmp::Reverse;
use std::collections::HashMap;
use std::io::{self, Read};

fn main() -> io::Result<()> {
    let mut text = String::new();
    io::stdin().read_to_string(&mut text)?;

    let mut counts: HashMap<String, u32> = HashMap::new();
    for word in text.split(|c: char| c.is_ascii() && !c.is_ascii_alphabetic()) {
        if !word.is_empty() {
            *counts.entry(word.to_ascii_lowercase()).or_insert(0) += 1;
        }
    }

    let mut entries: Vec<_> = counts.into_iter().collect();
    entries.sort_unstable_by(|(a, m), (b, n)| (Reverse(m), a).cmp(&(Reverse(n), b)));
    println!("{} words", entries.len());
    for (word, count) in entries.iter().take(20) {
        println!("{count}\t{word}");
    }
    Ok(())
}
