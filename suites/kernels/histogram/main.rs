// Histogram: equalize the brightness of a colour image of bytes by its
// histogram, keeping its colour, after Halide's apps/hist (MIT), over a
// window of a taller image that moves down a row each round.

const ROUNDS: usize = 12;

fn next(x: u64) -> u64 {
    let mut x = x;
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    x
}

// The colour planes `planes`, each `w` by `h`, equalized into `out`, using
// `luma` for scratch.
fn equalize(planes: [&[u8]; 3], w: usize, h: usize, luma: &mut [f32], out: &mut [u8]) {
    let [red, green, blue] = planes;
    let n = w * h;
    let mut hist = [0i32; 256];
    for i in 0..n {
        luma[i] = 0.299 * red[i] as f32 + 0.587 * green[i] as f32 + 0.114 * blue[i] as f32;
        hist[luma[i].clamp(0.0, 255.0) as usize] += 1;
    }
    let mut cdf = [0i32; 256];
    cdf[0] = hist[0];
    for b in 1..256 {
        cdf[b] = cdf[b - 1] + hist[b];
    }
    let scale = 255.0 / (h * w) as f32;
    for i in 0..n {
        let y = luma[i];
        let cr = (red[i] as f32 - y) * 0.713 + 128.0;
        let cb = (blue[i] as f32 - y) * 0.564 + 128.0;
        let eq = (cdf[y.clamp(0.0, 255.0) as u8 as usize] as f32 * scale).clamp(0.0, 255.0);
        out[i] = (eq + (cr - 128.0) * 1.4).clamp(0.0, 255.0) as u8;
        out[n + i] = (eq - 0.343 * (cb - 128.0) - 0.711 * (cr - 128.0)).clamp(0.0, 255.0) as u8;
        out[2 * n + i] = (eq + 1.765 * (cb - 128.0)).clamp(0.0, 255.0) as u8;
    }
}

fn main() {
    let w: usize = std::env::args().nth(1).unwrap().parse().unwrap();
    let h = w;
    // Each colour plane is ROUNDS rows taller than a round's window.
    let stride = w * (h + ROUNDS);
    let mut r: u64 = 12345;
    let input: Vec<u8> = (0..3 * stride)
        .map(|_| {
            r = next(r);
            (r % 256) as u8
        })
        .collect();
    let n = w * h;
    let mut luma = vec![0.0f32; n];
    let mut output = vec![0u8; 3 * n];
    // The sum of every byte of every round's output.
    let mut checksum: i64 = 0;
    for round in 0..ROUNDS {
        let plane = |c: usize| &input[c * stride + round * w..][..n];
        equalize([plane(0), plane(1), plane(2)], w, h, &mut luma, &mut output);
        for &v in &output {
            checksum += v as i64;
        }
    }
    println!("{w}\n{checksum}");
}
