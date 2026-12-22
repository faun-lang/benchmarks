// K-nucleotide: count every run of k bases of a DNA sequence in a hash map.
use std::collections::HashMap;
use std::io::{self, BufRead};

fn code(base: u8) -> u8 {
    match base {
        b'A' | b'a' => 0,
        b'C' | b'c' => 1,
        b'G' | b'g' => 2,
        _ => 3,
    }
}

// Each run of k bases is keyed by its bases, two bits each.
fn count(sequence: &[u8], k: usize) -> HashMap<u64, u32> {
    let mask = (1 << (2 * k)) - 1;
    let mut counts = HashMap::new();
    let mut key = 0;
    for (i, &base) in sequence.iter().enumerate() {
        key = (key << 2 | u64::from(base)) & mask;
        if i + 1 >= k {
            *counts.entry(key).or_insert(0) += 1;
        }
    }
    counts
}

fn print_frequencies(sequence: &[u8], k: usize) {
    let mut counts: Vec<(u64, u32)> = count(sequence, k).into_iter().collect();
    counts.sort_unstable_by_key(|&(key, count)| (std::cmp::Reverse(count), key));
    let total = (sequence.len() - k + 1) as f64;
    for (key, count) in counts {
        let run: String = (0..k)
            .map(|j| b"ACGT"[(key >> (2 * (k - 1 - j)) & 3) as usize] as char)
            .collect();
        println!("{run} {:.3}", 100.0 * count as f64 / total);
    }
    println!();
}

fn print_count(sequence: &[u8], run: &str) {
    let key = run
        .bytes()
        .fold(0, |key, base| key << 2 | u64::from(code(base)));
    let count = count(sequence, run.len()).get(&key).copied().unwrap_or(0);
    println!("{count}\t{run}");
}

fn main() {
    let mut lines = io::stdin().lock().lines().map(Result::unwrap);
    lines.by_ref().find(|line| line.starts_with(">THREE"));
    let sequence: Vec<u8> = lines
        .take_while(|line| !line.starts_with('>'))
        .flat_map(|line| line.into_bytes())
        .map(code)
        .collect();

    print_frequencies(&sequence, 1);
    print_frequencies(&sequence, 2);
    for run in [
        "GGT",
        "GGTA",
        "GGTATT",
        "GGTATTTTAATT",
        "GGTATTTTAATTTATAGT",
    ] {
        print_count(&sequence, run);
    }
}
