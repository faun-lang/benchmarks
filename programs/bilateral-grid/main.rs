// Bilateral grid: smooth an image but not its edges, through a coarse grid of its pixels by place and intensity.

const CELL: usize = 8;
const LEVELS: usize = 16;
const DEPTH: usize = 256 / LEVELS + 1;

struct SplitMix64(u64);

impl SplitMix64 {
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9e3779b97f4a7c15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
        z ^ (z >> 31)
    }
}

/// Each cell of `from` with its neighbours along one axis, weighted 1 4 6 4 1,
/// into `to`. Neighbours along the axis are `stride` apart and it is `extent`
/// long; cells past its ends count as zero.
fn blur(from: &[f64], to: &mut [f64], stride: usize, extent: usize) {
    const WEIGHTS: [f64; 5] = [1.0, 4.0, 6.0, 4.0, 1.0];
    for (i, cell) in to.iter_mut().enumerate() {
        let at = i / stride % extent;
        let mut sum = 0.0;
        for (k, weight) in WEIGHTS.iter().enumerate() {
            if at + k >= 2 && at + k < extent + 2 {
                sum += weight * from[i + k * stride - 2 * stride];
            }
        }
        *cell = sum;
    }
}

/// Blurs `grid` along intensity, across and down into `blurred`, overwriting
/// `grid` on the way.
fn blur_grid(grid: &mut [f64], blurred: &mut [f64], width: usize) {
    blur(grid, blurred, 1, DEPTH);
    blur(blurred, grid, DEPTH, width);
    blur(grid, blurred, DEPTH * width, width);
}

fn lerp(a: f64, b: f64, t: f64) -> f64 {
    a + (b - a) * t
}

/// The grid at pixel (x, y) of intensity k, between the eight cells around it.
fn sample(grid: &[f64], width: usize, x: usize, y: usize, k: usize) -> f64 {
    let i = ((y / CELL) * width + x / CELL) * DEPTH + k / LEVELS;
    let (across, down) = (DEPTH, width * DEPTH);
    let tx = (x % CELL) as f64 / CELL as f64;
    let ty = (y % CELL) as f64 / CELL as f64;
    let tz = (k % LEVELS) as f64 / LEVELS as f64;
    let plane = |i: usize| {
        lerp(
            lerp(grid[i], grid[i + across], tx),
            lerp(grid[i + down], grid[i + down + across], tx),
            ty,
        )
    };
    lerp(plane(i), plane(i + 1), tz)
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1024);
    let mut random = SplitMix64(42);
    let mut image = Vec::with_capacity(n * n);
    for y in 0..n {
        for x in 0..n {
            let square = (x / 32 + y / 32) % 2 * 128;
            let value = ((x + y) * 96 / n + square) as i64 + (random.next() >> 59) as i64 - 16;
            image.push(value.clamp(0, 255) as u8);
        }
    }

    let width = n / CELL + 2;
    let mut sums = vec![0.0; width * width * DEPTH];
    let mut counts = vec![0.0; width * width * DEPTH];
    for y in 0..n {
        for x in 0..n {
            let k = image[y * n + x] as usize;
            let i = ((y + CELL / 2) / CELL * width + (x + CELL / 2) / CELL) * DEPTH
                + (k + LEVELS / 2) / LEVELS;
            sums[i] += k as f64;
            counts[i] += 1.0;
        }
    }
    let mut blurred_sums = vec![0.0; sums.len()];
    let mut blurred_counts = vec![0.0; counts.len()];
    blur_grid(&mut sums, &mut blurred_sums, width);
    blur_grid(&mut counts, &mut blurred_counts, width);

    let (mut total, mut change) = (0i64, 0i64);
    for y in 0..n {
        for x in 0..n {
            let k = image[y * n + x] as usize;
            let smoothed =
                sample(&blurred_sums, width, x, y, k) / sample(&blurred_counts, width, x, y, k);
            let rounded = (smoothed + 0.5) as i64;
            total += rounded;
            change += (rounded - k as i64).abs();
        }
    }
    println!("{total} {change}");
}
