// NL-means: denoise an image, each pixel the mean of those around it weighted by how alike their patches are.
import std;
import os;

// Offsets and patches both reach 3 pixels each way: a 7 by 7 window, 7 by 7 patches.
let RADIUS = 3;
let SIDE = 7;

// SplitMix64.
fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn pixel(image: f64[:], n: i64, x: i64, y: i64) -> f64 {
    return image[clamp(y, 0, n - 1) * n + clamp(x, 0, n - 1)];
}

// Near exp(-distance / 0.7): (1 - distance / 180) to the 256th power, by squaring eight times.
fn weight(distance: f64) -> f64 {
    var w = 1.0 - distance / 180.0;
    if w < 0.0 { return 0.0; }
    for i in 8 { w *= w; }
    return w;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: nl-means N"); }
    var image: f64[>..] = [];
    var state: u64 = 42;
    for y in n {
        for x in n {
            let noise = (next_random(state) >> 11) as f64 / 9007199254740992.0;
            image.push(0.75 * ((x + y) as f64 / (2 * n) as f64) + 0.25 * noise);
        }
    }

    let p = n + SIDE - 1;
    var differences: f64[>..] = [];
    var columns: f64[>..] = [];
    var sums: f64[>..] = [];
    var weights: f64[>..] = [];
    differences.resize(p * p, 0.0);
    columns.resize(n * p, 0.0);
    sums.resize(n * n, 0.0);
    weights.resize(n * n, 0.0);
    for dy in -RADIUS..RADIUS + 1 {
        for dx in -RADIUS..RADIUS + 1 {
            for y in p {
                for x in p {
                    let d = pixel(image, n, x - RADIUS, y - RADIUS) - pixel(image, n, x - RADIUS + dx, y - RADIUS + dy);
                    differences[y * p + x] = d * d;
                }
            }
            for y in n {
                for x in p {
                    var sum = 0.0;
                    for t in SIDE { sum += differences[(y + t) * p + x]; }
                    columns[y * p + x] = sum;
                }
            }
            for y in n {
                for x in n {
                    var distance = 0.0;
                    for t in SIDE { distance += columns[y * p + x + t]; }
                    let w = weight(distance);
                    sums[y * n + x] += w * pixel(image, n, x + dx, y + dy);
                    weights[y * n + x] += w;
                }
            }
        }
    }

    var sum = 0;
    for i in n * n { sum += (sums[i] / weights[i] * 255.0 + 0.5) as i64; }
    print(sum);
}
