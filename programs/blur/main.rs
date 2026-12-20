// Blur: soften a square image of bytes 64 times, each pixel with the eight around it.

fn blur(n: usize, from: &[u8], to: &mut [u8]) {
    for y in 1..n - 1 {
        for x in 1..n - 1 {
            let i = y * n + x;
            let pixel = |i: usize| from[i] as u32;
            let sum = pixel(i - n - 1)
                + 2 * pixel(i - n)
                + pixel(i - n + 1)
                + 2 * pixel(i - 1)
                + 4 * pixel(i)
                + 2 * pixel(i + 1)
                + pixel(i + n - 1)
                + 2 * pixel(i + n)
                + pixel(i + n + 1);
            to[i] = (sum / 16) as u8;
        }
    }
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1024);
    let mut random: u64 = 12345;
    let mut a: Vec<u8> = (0..n * n)
        .map(|_| {
            random ^= random << 13;
            random ^= random >> 7;
            random ^= random << 17;
            (random % 256) as u8
        })
        .collect();
    let mut b = vec![0; n * n];
    for _ in 0..32 {
        blur(n, &a, &mut b);
        blur(n, &b, &mut a);
    }
    let total: u64 = a.iter().map(|&pixel| pixel as u64).sum();
    println!("{total}");
}
