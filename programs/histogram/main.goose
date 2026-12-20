// Histogram: equalise the brightness of colour frames through a histogram of it.
import std;
import os;

let SIZE = 512;
let PIXELS = SIZE * SIZE;

struct Pixel { red: u8, green: u8, blue: u8 }

var state: u64 = 42;

// SplitMix64.
fn next() -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn luma(p: Pixel) -> f64 { 0.299 * p.red + 0.587 * p.green + 0.114 * p.blue }

// The value clamped to 0 to 255 and truncated.
fn to_byte(value: f64) -> i64 { clamp(value, 0.0, 255.0) as i64 }

fn main() {
    let frames, ok = parse_int(args()[1]);
    guard ok else { abort("usage: histogram FRAMES"); }
    var image: Pixel[>..] = [];
    image.push_n(Pixel { red: 0, green: 0, blue: 0 }, PIXELS);
    var red = 0;
    var green = 0;
    var blue = 0;
    for frame in frames {
        for y in SIZE {
            for x in SIZE {
                let noise = next();
                image[y * SIZE + x] = Pixel {
                    red: (x * 192 / SIZE + (noise & 63) as i64) as u8,
                    green: (y * 192 / SIZE + (noise >> 8 & 63) as i64) as u8,
                    blue: ((x + y) * 96 / SIZE + (noise >> 16 & 63) as i64) as u8,
                };
            }
        }

        var cdf: i64[>..] = [];
        cdf.push_n(0, 256);
        for p in image { cdf[to_byte(luma(p))] += 1; }
        for level in 1..256 { cdf[level] += cdf[level - 1]; }

        for p in image {
            let y = luma(p);
            let cr = (p.red - y) * 0.713 + 128.0;
            let cb = (p.blue - y) * 0.564 + 128.0;
            let equalised = cdf[to_byte(y)] as f64 * (255.0 / PIXELS);
            red += to_byte(equalised + (cr - 128.0) * 1.4);
            green += to_byte(equalised - 0.343 * (cb - 128.0) - 0.711 * (cr - 128.0));
            blue += to_byte(equalised + 1.765 * (cb - 128.0));
        }
    }
    print(red, " ", green, " ", blue);
}
