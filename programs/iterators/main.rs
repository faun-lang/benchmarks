// Iterators: filter and map a long sequence of numbers, and sum what is left.

fn mix(i: u64) -> u64 {
    let mut z = i.wrapping_add(0x9e3779b97f4a7c15);
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

fn main() {
    let n: u64 = std::env::args()
        .nth(1)
        .and_then(|n| n.parse().ok())
        .expect("usage: iterators N");
    let (count, sum, largest) = (0..10)
        .flat_map(|round| {
            (round * n..round * n + n)
                .map(|i| mix(i) % 1000)
                .filter(|a| a % 3 != 0)
                .map(|a| a * a)
                .enumerate()
                .filter(|(k, _)| k % 2 == 0)
                .map(|(k, b)| b + k as u64)
        })
        .fold((0u64, 0u64, 0u64), |(count, sum, largest), c| {
            (count + 1, sum.wrapping_add(c), largest.max(c))
        });
    println!("count {count}\nsum {sum}\nlargest {largest}");
}
