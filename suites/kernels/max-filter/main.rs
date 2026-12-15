// Max filter: the brightest value within a circle of radius 26 around each
// pixel of a colour image, after Halide's apps/max_filter (MIT), over a
// window of a taller image that moves down a row each round.

const ROUNDS: usize = 2;
const RADIUS: i64 = 26;
// The halvings of the tallest column a pixel looks along: ceil(log2(RADIUS)) + 1.
const SLICES: usize = 6;

fn next(x: u64) -> u64 {
    let mut x = x;
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    x
}

// The plane `input`, `w` by `h`, filtered into `out`. `slices` holds
// SLICES planes, each `w` wide, from RADIUS + 1 rows above the image to its
// last row; slice t holds the brightest of each 2^t rows going down.
fn max_filter(input: &[f32], w: usize, h: usize, slices: &mut [Vec<f32>], out: &mut [f32]) {
    let top = RADIUS + 1;
    let row = |y: i64| ((y + top) as usize) * w;
    for y in -top..h as i64 {
        let from = y.clamp(0, h as i64 - 1) as usize * w;
        slices[0][row(y)..][..w].copy_from_slice(&input[from..][..w]);
    }
    for t in 1..SLICES {
        let (done, rest) = slices.split_at_mut(t);
        let (last, slice) = (&done[t - 1], &mut rest[0]);
        for y in -top..h as i64 {
            // Rows past the last are the last, in every slice.
            let below = (y + (1 << (t - 1))).min(h as i64 - 1);
            for x in 0..w {
                slice[row(y) + x] = last[row(y) + x].max(last[row(below) + x]);
            }
        }
    }
    // For each column across the circle: the rows above and below the pixel
    // to read, and the slice to read them from, which together span the
    // circle's height there.
    let columns: Vec<(i64, i64, i64, usize)> = (-RADIUS..=RADIUS)
        .map(|dx| {
            let radius = RADIUS as f32 + 0.25;
            let height = (0..=RADIUS)
                .filter(|dy| ((dx * dx + dy * dy) as f32) < radius * radius)
                .count() as i64;
            let t = height.clamp(0, RADIUS + 1);
            // floor(log2(2t + 1))
            let slice = (63 - (2 * t + 1).leading_zeros() as i64).clamp(0, SLICES as i64);
            let second = t + 1 - (1 << slice).clamp(0, 2 * RADIUS);
            (dx, -t, second, slice as usize)
        })
        .collect();
    for y in 0..h as i64 {
        for x in 0..w as i64 {
            let mut best: f32 = 0.0;
            for &(dx, first, second, slice) in &columns {
                let column = (x + dx).clamp(0, w as i64 - 1) as usize;
                let a = slices[slice][row(y + first) + column];
                let b = slices[slice][row(y + second) + column];
                best = best.max(a.max(b));
            }
            out[y as usize * w + x as usize] = best;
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
    let rows = h + RADIUS as usize + 1;
    let mut slices = vec![vec![0.0f32; rows * w]; SLICES];
    let mut output = vec![0.0f32; n];
    // The sum of every output value, in 65535ths, cut to a whole number.
    let mut checksum: i64 = 0;
    for round in 0..ROUNDS {
        for c in 0..3 {
            let plane = &input[c * stride + round * w..][..n];
            max_filter(plane, w, h, &mut slices, &mut output);
            for v in &output {
                checksum += (v * 65535.0) as i64;
            }
        }
    }
    println!("{w}\n{checksum}");
}
