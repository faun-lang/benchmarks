// Sort shapes: sort random, repetitive, ascending and descending numbers with the library's sort.

#[derive(Clone, Copy)]
enum Shape {
    Random,
    Duplicates,
    Ascending,
    Descending,
}

fn numbers(n: u64, shape: Shape) -> Vec<u64> {
    let mut seed = 42;
    (0..n)
        .map(|i| {
            seed = seed * 48271 % 2147483647;
            match shape {
                Shape::Random => seed,
                Shape::Duplicates => seed % 7,
                Shape::Ascending => i,
                Shape::Descending => n - i,
            }
        })
        .collect()
}

fn main() {
    let n: u64 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    for shape in [
        Shape::Random,
        Shape::Duplicates,
        Shape::Ascending,
        Shape::Descending,
    ] {
        let mut numbers = numbers(n, shape);
        numbers.sort_unstable();
        let checksum = (1..)
            .zip(&numbers)
            .fold(0u64, |sum, (i, x)| sum.wrapping_add(x.wrapping_mul(i)));
        println!("{checksum}");
    }
}
