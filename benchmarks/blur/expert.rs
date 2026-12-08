// Blur: 16 passes of a 3x3 blur over a square image of bytes, a row at a
// time over slices, which leaves no bounds check in the inner loop.
// After Goose's bench/rust/blur_windows.rs (Apache-2.0), changed to take its
// size as an argument.

const PASSES: i64 = 16;

fn blur(src: &[u8], dst: &mut [u8], w: usize) {
    for y in 1..w - 1 {
        let a = &src[(y - 1) * w..y * w];
        let b = &src[y * w..(y + 1) * w];
        let c = &src[(y + 1) * w..(y + 2) * w];
        let d = &mut dst[y * w + 1..y * w + w - 1];
        for (((wa, wb), wc), o) in a.windows(3).zip(b.windows(3)).zip(c.windows(3)).zip(d) {
            let s = wa[0] as u16
                + wa[1] as u16 * 2
                + wa[2] as u16
                + wb[0] as u16 * 2
                + wb[1] as u16 * 4
                + wb[2] as u16 * 2
                + wc[0] as u16
                + wc[1] as u16 * 2
                + wc[2] as u16;
            *o = (s >> 4) as u8;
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
