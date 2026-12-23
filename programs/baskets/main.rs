// Baskets: add up each small order by product in a hash map of its own, and price it.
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
    let (mut products, mut free, mut total) = (0, 0, 0);
    for order in 0..n {
        let mut basket: HashMap<u64, u64> = HashMap::new();
        let lines = mix(9 * order) % 8 + 1;
        for line in 1..=lines {
            let r = mix(9 * order + line);
            *basket.entry(r % 30).or_default() += (r >> 32) % 3 + 1;
        }
        products += basket.len();
        for (product, quantity) in &basket {
            free += quantity / 3;
            total += (quantity - quantity / 3) * (99 + 50 * product);
        }
    }
    println!("products {products}\nfree {free}\ntotal {total}");
}
