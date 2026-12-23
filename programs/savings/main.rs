// Savings: add interest to every account in a hash map, month after month.
use std::collections::HashMap;

fn mix(i: u64) -> u64 {
    let mut z = i.wrapping_add(0x9e3779b97f4a7c15);
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

fn main() {
    let n: u64 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut accounts = HashMap::new();
    for i in 0..n {
        accounts.insert(mix(i), 100 * (i % 1000 + 1));
    }

    let deposits = n / 100;
    for month in 0..120 {
        for k in 0..deposits {
            let r = mix(n + month * deposits + k);
            *accounts.entry(mix(r % n)).or_default() += (r >> 32) % 10000 + 1;
        }
        for balance in accounts.values_mut() {
            *balance += *balance / 1000;
        }
    }

    let (mut total, mut checksum) = (0, 0u64);
    for (number, balance) in &accounts {
        total += balance;
        checksum = checksum.wrapping_add(number.wrapping_mul(*balance));
    }
    println!(
        "accounts {}\ntotal {total}\nchecksum {checksum}",
        accounts.len()
    );
}
