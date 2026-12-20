// Local Laplacian: bring out an image's detail with Laplacian pyramids at eight intensity levels.

const LEVELS: usize = 8;
const DEPTH: usize = 8;

/// SplitMix64.
struct Random(u64);

impl Random {
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9e3779b97f4a7c15);
        let z = (self.0 ^ self.0 >> 30).wrapping_mul(0xbf58476d1ce4e5b9);
        let z = (z ^ z >> 27).wrapping_mul(0x94d049bb133111eb);
        z ^ z >> 31
    }

    fn uniform(&mut self) -> f64 {
        (self.next() >> 11) as f64 / 9007199254740992.0
    }
}

fn clamp(i: isize, n: usize) -> usize {
    i.clamp(0, n as isize - 1) as usize
}

/// The other coarse pixel that fine pixel `i` lies between: the next for an odd `i`, the one before for an even one.
fn far(i: usize) -> isize {
    if i % 2 == 1 {
        (i / 2 + 1) as isize
    } else {
        (i / 2) as isize - 1
    }
}

/// An image `n` across, filtered by [1 3 3 1] / 8 down its columns and then along its rows, keeping every other pixel.
fn downsample(f: &[f64], n: usize) -> Vec<f64> {
    let m = (n + 1) / 2;
    let mut rows = vec![0.0; m * n];
    for y in 0..m {
        let row = |dy: isize| clamp(2 * y as isize + dy, n) * n;
        for x in 0..n {
            rows[y * n + x] =
                (f[row(-1) + x] + 3.0 * (f[row(0) + x] + f[row(1) + x]) + f[row(2) + x]) / 8.0;
        }
    }
    let mut out = vec![0.0; m * m];
    for y in 0..m {
        let row = &rows[y * n..(y + 1) * n];
        for x in 0..m {
            let at = |dx: isize| row[clamp(2 * x as isize + dx, n)];
            out[y * m + x] = (at(-1) + 3.0 * (at(0) + at(1)) + at(2)) / 8.0;
        }
    }
    out
}

/// An image `m` across, stretched to `n` across along its rows and then down its columns.
fn upsample(c: &[f64], m: usize, n: usize) -> Vec<f64> {
    let mut rows = vec![0.0; n * m];
    for y in 0..m {
        for x in 0..n {
            rows[y * n + x] = 0.75 * c[y * m + x / 2] + 0.25 * c[y * m + clamp(far(x), m)];
        }
    }
    let mut out = vec![0.0; n * n];
    for y in 0..n {
        for x in 0..n {
            out[y * n + x] = 0.75 * rows[y / 2 * n + x] + 0.25 * rows[clamp(far(y), m) * n + x];
        }
    }
    out
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1024);
    let mut sizes = [n; DEPTH];
    for j in 1..DEPTH {
        sizes[j] = (sizes[j - 1] + 1) / 2;
    }

    let mut random = Random(42);
    let mut gray = Vec::with_capacity(n * n);
    for y in 0..n {
        for x in 0..n {
            gray.push(0.75 * ((x + y) as f64 / (2 * n) as f64) + 0.25 * random.uniform());
        }
    }

    let span = 256 * (LEVELS - 1);
    let remap: Vec<f64> = (0..=2 * span)
        .map(|i| {
            let t = (i as f64 - span as f64) / 256.0;
            t / (1.0 + t * t) / (LEVELS - 1) as f64
        })
        .collect();

    let mut input = vec![gray];
    for j in 1..DEPTH {
        input.push(downsample(&input[j - 1], sizes[j - 1]));
    }
    let mut output: Vec<Vec<f64>> = sizes.iter().map(|&s| vec![0.0; s * s]).collect();

    for k in 0..LEVELS {
        let mut g: Vec<f64> = input[0]
            .iter()
            .map(|&v| {
                v + remap[(v * (LEVELS - 1) as f64 * 256.0) as usize + 256 * (LEVELS - 1 - k)]
            })
            .collect();
        for j in 0..DEPTH {
            let coarse = (j + 1 < DEPTH).then(|| downsample(&g, sizes[j]));
            let up = coarse.as_ref().map(|c| upsample(c, sizes[j + 1], sizes[j]));
            for i in 0..sizes[j] * sizes[j] {
                let detail = match &up {
                    Some(up) => g[i] - up[i],
                    None => g[i],
                };
                let level = input[j][i] * (LEVELS - 1) as f64;
                let low = (level as usize).min(LEVELS - 2);
                let above = level - low as f64;
                if k == low {
                    output[j][i] += (1.0 - above) * detail;
                } else if k == low + 1 {
                    output[j][i] += above * detail;
                }
            }
            if let Some(coarse) = coarse {
                g = coarse;
            }
        }
    }

    for j in (0..DEPTH - 1).rev() {
        let up = upsample(&output[j + 1], sizes[j + 1], sizes[j]);
        for (v, coarse) in output[j].iter_mut().zip(up) {
            *v += coarse;
        }
    }

    let sum: i64 = output[0]
        .iter()
        .map(|v| (v.clamp(0.0, 1.0) * 255.0 + 0.5) as i64)
        .sum();
    println!("{sum}");
}
