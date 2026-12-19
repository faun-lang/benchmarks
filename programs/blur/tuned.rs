// Blur: soften a square image of bytes 64 times, each pixel with the eight around it, a row at a time.

// Three rows of the source and one of the destination, walked by windows of
// three, leave no bounds to check in the inner loop.
fn blur(n: usize, from: &[u8], to: &mut [u8]) {
    for y in 1..n - 1 {
        let above = &from[(y - 1) * n..y * n];
        let row = &from[y * n..(y + 1) * n];
        let below = &from[(y + 1) * n..(y + 2) * n];
        let out = &mut to[y * n + 1..(y + 1) * n - 1];
        let windows = above.windows(3).zip(row.windows(3)).zip(below.windows(3));
        for (((a, r), b), o) in windows.zip(out) {
            let sum = a[0] as u32
                + 2 * a[1] as u32
                + a[2] as u32
                + 2 * r[0] as u32
                + 4 * r[1] as u32
                + 2 * r[2] as u32
                + b[0] as u32
                + 2 * b[1] as u32
                + b[2] as u32;
            *o = (sum / 16) as u8;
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
    let total: u64 = a.iter().map(|&p| p as u64).sum();
    println!("{total}");
}
