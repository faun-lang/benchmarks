// NL-means: denoise an image, each pixel the mean of those around it weighted by how alike their patches are.

/// Offsets and patches both reach 3 pixels each way: a 7 by 7 window, 7 by 7 patches.
const RADIUS: isize = 3;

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

fn pixel(image: &[f64], n: usize, x: isize, y: isize) -> f64 {
    let last = n as isize - 1;
    image[y.clamp(0, last) as usize * n + x.clamp(0, last) as usize]
}

/// Near exp(-distance / 0.7): (1 - distance / 180) to the 256th power, by squaring eight times.
fn weight(distance: f64) -> f64 {
    let mut w = 1.0 - distance / 180.0;
    if w < 0.0 {
        return 0.0;
    }
    for _ in 0..8 {
        w *= w;
    }
    w
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(512);
    let mut random = Random(42);
    let mut image = Vec::with_capacity(n * n);
    for y in 0..n {
        for x in 0..n {
            image.push(0.75 * ((x + y) as f64 / (2 * n) as f64) + 0.25 * random.uniform());
        }
    }

    let side = 2 * RADIUS as usize + 1;
    let p = n + side - 1;
    let mut differences = vec![0.0; p * p];
    let mut columns = vec![0.0; n * p];
    let mut sums = vec![0.0; n * n];
    let mut weights = vec![0.0; n * n];
    for dy in -RADIUS..=RADIUS {
        for dx in -RADIUS..=RADIUS {
            for y in 0..p {
                for x in 0..p {
                    let (x, y) = (x as isize - RADIUS, y as isize - RADIUS);
                    let d = pixel(&image, n, x, y) - pixel(&image, n, x + dx, y + dy);
                    differences[(y + RADIUS) as usize * p + (x + RADIUS) as usize] = d * d;
                }
            }
            for y in 0..n {
                for x in 0..p {
                    columns[y * p + x] = (0..side).map(|t| differences[(y + t) * p + x]).sum();
                }
            }
            for y in 0..n {
                for x in 0..n {
                    let distance: f64 = columns[y * p + x..y * p + x + side].iter().sum();
                    let w = weight(distance);
                    sums[y * n + x] += w * pixel(&image, n, x as isize + dx, y as isize + dy);
                    weights[y * n + x] += w;
                }
            }
        }
    }

    let sum: i64 = sums
        .iter()
        .zip(&weights)
        .map(|(s, w)| (s / w * 255.0 + 0.5) as i64)
        .sum();
    println!("{sum}");
}
