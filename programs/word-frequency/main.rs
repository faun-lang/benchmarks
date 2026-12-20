// Word frequency: count the words of a text, and print the twenty most frequent.

use std::cmp::Reverse;
use std::collections::HashMap;
use std::io::{self, Read};

fn main() -> io::Result<()> {
    let mut text = String::new();
    io::stdin().read_to_string(&mut text)?;
    text.make_ascii_lowercase();

    // A word is a run of letters, and any character past ASCII is one.
    let mut counts: HashMap<&str, u32> = HashMap::new();
    for word in text.split(|c: char| c.is_ascii() && !c.is_ascii_alphabetic()) {
        if !word.is_empty() {
            *counts.entry(word).or_default() += 1;
        }
    }

    let mut entries: Vec<_> = counts.into_iter().collect();
    entries.sort_unstable_by_key(|&(word, count)| (Reverse(count), word));
    println!("{} words", entries.len());
    for (word, count) in entries.iter().take(20) {
        println!("{count}\t{word}");
    }
    Ok(())
}
