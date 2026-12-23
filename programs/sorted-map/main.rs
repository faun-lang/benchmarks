// Sorted map: insert, look up, visit in ranges and remove keys in a map that keeps them in order.
use std::collections::BTreeMap;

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
    let mut map = BTreeMap::new();
    for i in 0..n {
        map.insert(mix(i), i);
    }
    for j in 0..n {
        map.remove(&mix(mix(3 * n + j) % n));
        map.insert(mix(n + j), n + j);
    }

    let (mut count, mut sum) = (0u64, 0u64);
    for j in 0..n {
        if let Some(value) = map.get(&mix(mix(4 * n + j) % (3 * n))) {
            count += 1;
            sum += value;
        }
    }
    println!("found {count} {sum}");

    let width = u64::MAX / n * 10;
    let (mut count, mut sum) = (0u64, 0u64);
    for j in 0..n / 4 {
        let low = mix(5 * n + j) % (u64::MAX - width);
        for (_, value) in map.range(low..low + width) {
            count += 1;
            sum += value;
        }
    }
    println!("in ranges {count} {sum}");

    let mut sum = 0u64;
    for _ in 0..10 {
        for value in map.values() {
            sum = sum.wrapping_mul(31).wrapping_add(*value);
        }
    }
    println!("walked {} {sum}", map.len());
}
