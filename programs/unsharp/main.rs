// Unsharp: sharpen a colour image by its difference from a Gaussian blur of
// its gray, after Halide's apps/unsharp (MIT), over a window of a taller
// image that moves down a row each round.

const ROUNDS: usize = 16;

// Halide's kernel for a sigma of 1.5, exp(-x^2 / (2 sigma^2)) / (sqrt(2 pi) sigma)
// for x from 0 to 3, worked out in floats.
const KERNEL: [f32; 4] = [0.265961498, 0.212965325, 0.109340042, 0.0359939747];

fn next(x: u64) -> u64 {
    let mut x = x;
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    x
}

// The sharpened image of the colour planes `planes`, each `w` by `h`, into
// `out`, using `gray` and `blur_y` for scratch.
fn unsharp(
    planes: [&[f32]; 3],
    w: usize,
    h: usize,
    gray: &mut [f32],
    blur_y: &mut [f32],
    out: &mut [f32],
) {
    let [red, green, blue] = planes;
    let n = w * h;
    for i in 0..n {
        gray[i] = 0.299 * red[i] + 0.587 * green[i] + 0.114 * blue[i];
    }
    for y in 0..h {
        let row = |d: isize| &gray[(y as isize + d).clamp(0, h as isize - 1) as usize * w..][..w];
        let rows = [row(-3), row(-2), row(-1), row(0), row(1), row(2), row(3)];
        for x in 0..w {
            blur_y[y * w + x] = KERNEL[0] * rows[3][x]
                + KERNEL[1] * (rows[2][x] + rows[4][x])
                + KERNEL[2] * (rows[1][x] + rows[5][x])
                + KERNEL[3] * (rows[0][x] + rows[6][x]);
        }
    }
    for y in 0..h {
        let row = &blur_y[y * w..][..w];
        for x in 0..w {
            let at = |d: isize| row[(x as isize + d).clamp(0, w as isize - 1) as usize];
            let blur_x = KERNEL[0] * row[x]
                + KERNEL[1] * (at(-1) + at(1))
                + KERNEL[2] * (at(-2) + at(2))
                + KERNEL[3] * (at(-3) + at(3));
            let i = y * w + x;
            let sharpen = 2.0 * gray[i] - blur_x;
            let ratio = sharpen / gray[i];
            for (c, plane) in planes.iter().enumerate() {
                out[c * n + i] = ratio * plane[i];
            }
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
    let mut gray = vec![0.0f32; n];
    let mut blur_y = vec![0.0f32; n];
    let mut output = vec![0.0f32; 3 * n];
    // Each output value, in thousandths, cut to a whole number and summed.
    let mut checksum: i64 = 0;
    for round in 0..ROUNDS {
        let plane = |c: usize| &input[c * stride + round * w..][..n];
        unsharp(
            [plane(0), plane(1), plane(2)],
            w,
            h,
            &mut gray,
            &mut blur_y,
            &mut output,
        );
        for v in &output {
            checksum += (v * 1000.0) as i64;
        }
    }
    println!("{w}\n{checksum}");
}
