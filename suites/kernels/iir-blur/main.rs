// IIR blur: blur a colour image by a first-order recursive filter run down
// and back up its columns, then its rows, after Halide's apps/iir_blur (MIT),
// over a window of a taller image that moves down a row each round.

const ROUNDS: usize = 12;

fn next(x: u64) -> u64 {
    let mut x = x;
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    x
}

// The plane `input`, `w` by `h`, blurred down its columns into `blur` and
// written transposed into `out`, `h` by `w`.
fn blur_cols_transpose(
    input: &[f32],
    w: usize,
    h: usize,
    alpha: f32,
    blur: &mut [f32],
    out: &mut [f32],
) {
    blur[..w].copy_from_slice(&input[..w]);
    for y in 1..h {
        for x in 0..w {
            blur[y * w + x] = (1.0 - alpha) * blur[(y - 1) * w + x] + alpha * input[y * w + x];
        }
    }
    for y in (0..h - 1).rev() {
        for x in 0..w {
            blur[y * w + x] = (1.0 - alpha) * blur[(y + 1) * w + x] + alpha * blur[y * w + x];
        }
    }
    for y in 0..h {
        for x in 0..w {
            out[x * h + y] = blur[y * w + x];
        }
    }
}

fn main() {
    let w: usize = std::env::args().nth(1).unwrap().parse().unwrap();
    let h = w;
    // Each colour plane is ROUNDS rows taller than a round's window.
    let stride = w * (h + ROUNDS);
    let mut r: u64 = 12345;
    let input: Vec<f32> = (0..3 * stride)
        .map(|_| {
            r = next(r);
            (r % 65535 + 1) as f32 / 65535.0
        })
        .collect();
    let n = w * h;
    let mut blur = vec![0.0f32; n];
    let mut across = vec![0.0f32; n];
    let mut output = vec![0.0f32; n];
    let alpha = 0.5;
    // Each output value, in millionths, cut to a whole number and summed.
    let mut checksum: i64 = 0;
    for round in 0..ROUNDS {
        for c in 0..3 {
            let plane = &input[c * stride + round * w..][..n];
            blur_cols_transpose(plane, w, h, alpha, &mut blur, &mut across);
            blur_cols_transpose(&across, h, w, alpha, &mut blur, &mut output);
            for v in &output {
                checksum += (v * 1000000.0) as i64;
            }
        }
    }
    println!("{w}\n{checksum}");
}
