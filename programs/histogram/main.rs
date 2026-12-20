// Histogram: equalise the brightness of colour frames through a histogram of it.

const SIZE: usize = 512;
const PIXELS: usize = SIZE * SIZE;

#[derive(Clone, Copy, Default)]
struct Pixel {
    red: u8,
    green: u8,
    blue: u8,
}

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

fn luma(p: Pixel) -> f64 {
    0.299 * p.red as f64 + 0.587 * p.green as f64 + 0.114 * p.blue as f64
}

/// The value clamped to 0 to 255 and truncated.
fn to_byte(value: f64) -> usize {
    value.clamp(0.0, 255.0) as usize
}

fn main() {
    let frames: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(10);
    let mut random = SplitMix64(42);
    let mut image = vec![Pixel::default(); PIXELS];
    let (mut red, mut green, mut blue) = (0, 0, 0);
    for _ in 0..frames {
        for y in 0..SIZE {
            for x in 0..SIZE {
                let noise = random.next();
                image[y * SIZE + x] = Pixel {
                    red: (x * 192 / SIZE) as u8 + (noise & 63) as u8,
                    green: (y * 192 / SIZE) as u8 + (noise >> 8 & 63) as u8,
                    blue: ((x + y) * 96 / SIZE) as u8 + (noise >> 16 & 63) as u8,
                };
            }
        }

        let mut cdf = [0usize; 256];
        for &p in &image {
            cdf[to_byte(luma(p))] += 1;
        }
        for level in 1..256 {
            cdf[level] += cdf[level - 1];
        }

        for &p in &image {
            let y = luma(p);
            let cr = (p.red as f64 - y) * 0.713 + 128.0;
            let cb = (p.blue as f64 - y) * 0.564 + 128.0;
            let equalised = cdf[to_byte(y)] as f64 * (255.0 / PIXELS as f64);
            red += to_byte(equalised + (cr - 128.0) * 1.4);
            green += to_byte(equalised - 0.343 * (cb - 128.0) - 0.711 * (cr - 128.0));
            blue += to_byte(equalised + 1.765 * (cb - 128.0));
        }
    }
    println!("{red} {green} {blue}");
}
