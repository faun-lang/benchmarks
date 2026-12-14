// K-nucleotide: count the runs of bases in a DNA sequence with a hash map,
// each run keyed by its bases packed two bits apiece.

use std::cmp::Reverse;
use std::collections::HashMap;
use std::io::{self, BufRead};

const BASES: [char; 4] = ['A', 'C', 'G', 'T'];

fn code(base: u8) -> u64 {
    match base.to_ascii_uppercase() {
        b'A' => 0,
        b'C' => 1,
        b'G' => 2,
        b'T' => 3,
        other => panic!("not a base: {other}"),
    }
}

/// The bases of the sequence named `>THREE`, as their codes.
fn read_third(input: impl BufRead) -> io::Result<Vec<u8>> {
    let mut codes = Vec::new();
    let mut found = false;
    for line in input.lines() {
        let line = line?;
        if found {
            codes.extend(line.bytes().map(|base| code(base) as u8));
        } else {
            found = line.starts_with(">THREE");
        }
    }
    Ok(codes)
}

/// How often each run of `k` bases occurs.
fn count(codes: &[u8], k: usize) -> HashMap<u64, u32> {
    let mask = (1 << (2 * k)) - 1;
    let mut counts = HashMap::new();
    let mut key = 0;
    for (i, &code) in codes.iter().enumerate() {
        key = (key << 2 | u64::from(code)) & mask;
        if i + 1 >= k {
            *counts.entry(key).or_insert(0) += 1;
        }
    }
    counts
}

fn name(key: u64, k: usize) -> String {
    (0..k)
        .rev()
        .map(|i| BASES[(key >> (2 * i) & 3) as usize])
        .collect()
}

fn print_shares(codes: &[u8], k: usize) {
    let total = (codes.len() + 1 - k) as f64;
    let mut counts: Vec<_> = count(codes, k).into_iter().collect();
    counts.sort_by_key(|&(key, count)| (Reverse(count), key));
    for (key, count) in counts {
        println!("{} {:.3}", name(key, k), 100.0 * f64::from(count) / total);
    }
    println!();
}

fn print_occurrences(codes: &[u8], run: &str) {
    let key = run.bytes().fold(0, |key, base| key << 2 | code(base));
    let counts = count(codes, run.len());
    println!("{}\t{run}", counts.get(&key).unwrap_or(&0));
}

fn main() -> io::Result<()> {
    let codes = read_third(io::stdin().lock())?;
    print_shares(&codes, 1);
    print_shares(&codes, 2);
    for run in [
        "GGT",
        "GGTA",
        "GGTATT",
        "GGTATTTTAATT",
        "GGTATTTTAATTTATAGT",
    ] {
        print_occurrences(&codes, run);
    }
    Ok(())
}
