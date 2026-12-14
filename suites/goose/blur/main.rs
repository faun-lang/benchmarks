// Blur: 16 passes of a 3x3 blur over a square image of bytes, each pixel
// found by its index in one flat array.
// After Goose's bench/rust/blur_index.rs (Apache-2.0), changed to take its
// size as an argument.

const PASSES: i64 = 16;

fn blur(src: &[u8], dst: &mut [u8], w: usize) {
    for y in 1..w - 1 {
        for x in 1..w - 1 {
            let i = y * w + x;
            let s = src[i - w - 1] as u16
                + src[i - w] as u16 * 2
                + src[i - w + 1] as u16
                + src[i - 1] as u16 * 2
                + src[i] as u16 * 4
                + src[i + 1] as u16 * 2
                + src[i + w - 1] as u16
                + src[i + w] as u16 * 2
                + src[i + w + 1] as u16;
            dst[i] = (s >> 4) as u8;
        }
    }
}

fn xs_next(x: u64) -> u64 {
    let mut v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

fn xs_mod(x: u64, k: i64) -> i64 {
    (x % k as u64) as i64
}

fn main() {
    let width: i64 = std::env::args()
        .nth(1)
        .and_then(|size| size.parse().ok())
        .expect("usage: blur WIDTH");
    let w = width as usize;
    let mut a: Vec<u8> = Vec::new();
    let mut b: Vec<u8> = Vec::new();
    let mut r: u64 = 12345;
    for _ in 0..width * width {
        r = xs_next(r);
        a.push(xs_mod(r, 256) as u8);
        b.push(0);
    }
    // Border pixels are never written, so b's border stays zero throughout.
    for _ in 0..PASSES / 2 {
        blur(&a, &mut b, w);
        blur(&b, &mut a, w);
    }
    let mut total: i64 = 0;
    for v in &a {
        total += *v as i64;
    }
    println!("{}", width);
    println!("{}", total);
}
