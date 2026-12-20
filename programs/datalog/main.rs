// Datalog: compute the transitive closure of a random graph by semi-naive evaluation.
use std::collections::{HashMap, HashSet};

const BLOCK: u32 = 64;

struct SplitMix64(u64);

impl SplitMix64 {
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9e3779b97f4a7c15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
        z ^ (z >> 31)
    }
}

fn main() {
    let n: u32 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut random = SplitMix64(0);
    let mut edge: HashMap<u32, Vec<u32>> = HashMap::new();
    let mut path: HashSet<(u32, u32)> = HashSet::new();
    let mut delta = Vec::new();
    let mut checksum = 0u64;
    for x in 0..n {
        let start = x / BLOCK * BLOCK;
        let size = (n - start).min(BLOCK);
        for _ in 0..random.next() % 3 + 1 {
            let y = start + (random.next() % size as u64) as u32;
            edge.entry(x).or_default().push(y);
            if path.insert((x, y)) {
                delta.push((x, y));
                checksum = checksum.wrapping_add(x as u64 * y as u64);
            }
        }
    }

    let mut rounds = 0;
    while !delta.is_empty() {
        rounds += 1;
        let mut fresh = Vec::new();
        for (x, y) in delta {
            for &z in &edge[&y] {
                if path.insert((x, z)) {
                    fresh.push((x, z));
                    checksum = checksum.wrapping_add(x as u64 * z as u64);
                }
            }
        }
        delta = fresh;
    }
    println!("{} {rounds} {checksum}", path.len());
}
