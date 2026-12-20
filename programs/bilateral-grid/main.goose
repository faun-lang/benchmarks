// Bilateral grid: smooth an image but not its edges, through a coarse grid of its pixels by place and intensity.
import std;
import os;

let CELL = 8;
let LEVELS = 16;
let DEPTH = 256 / LEVELS + 1;

var state: u64 = 42;

// SplitMix64.
fn next() -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// Each cell of `from` with its neighbours along one axis, weighted 1 4 6 4 1,
// into `to`. Neighbours along the axis are `stride` apart and it is `extent`
// long; cells past its ends count as zero.
fn blur(from: f64[:], to: f64[:], stride: i64, extent: i64) {
    let weights = [1.0, 4.0, 6.0, 4.0, 1.0];
    for i in to.len {
        let at = i / stride % extent;
        var sum = 0.0;
        for k in -2..3 {
            if at + k >= 0 && at + k < extent { sum += weights[k + 2] * from[i + k * stride]; }
        }
        to[i] = sum;
    }
}

// Blurs `grid` along intensity, across and down into `blurred`, overwriting
// `grid` on the way.
fn blur_grid(grid: f64[:], blurred: f64[:], width: i64) {
    blur(grid, blurred, 1, DEPTH);
    blur(blurred, grid, DEPTH, width);
    blur(grid, blurred, DEPTH * width, width);
}

// The grid at pixel (x, y) of intensity k, between the eight cells around it.
fn sample(grid: f64[:], width: i64, x: i64, y: i64, k: i64) -> f64 {
    let i = ((y / CELL) * width + x / CELL) * DEPTH + k / LEVELS;
    let across = DEPTH;
    let down = width * DEPTH;
    let tx = (x % CELL) as f64 / CELL;
    let ty = (y % CELL) as f64 / CELL;
    let tz = (k % LEVELS) as f64 / LEVELS;
    let low = lerp(lerp(grid[i], grid[i + across], tx), lerp(grid[i + down], grid[i + down + across], tx), ty);
    let high = lerp(lerp(grid[i + 1], grid[i + 1 + across], tx), lerp(grid[i + 1 + down], grid[i + 1 + down + across], tx), ty);
    return lerp(low, high, tz);
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: bilateral-grid N"); }
    var image: u8[>..] = [];
    for y in n {
        for x in n {
            let square = (x / 32 + y / 32) % 2 * 128;
            let value = (x + y) * 96 / n + square + (next() >> 59) as i64 - 16;
            image.push(clamp(value, 0, 255) as u8);
        }
    }

    let width = n / CELL + 2;
    let cells = width * width * DEPTH;
    var sums: f64[>..] = [];
    var counts: f64[>..] = [];
    sums.push_n(0.0, cells);
    counts.push_n(0.0, cells);
    for y in n {
        for x in n {
            let k = image[y * n + x] as i64;
            let i = ((y + CELL / 2) / CELL * width + (x + CELL / 2) / CELL) * DEPTH + (k + LEVELS / 2) / LEVELS;
            sums[i] += k as f64;
            counts[i] += 1.0;
        }
    }
    var blurred_sums: f64[>..] = [];
    var blurred_counts: f64[>..] = [];
    blurred_sums.push_n(0.0, cells);
    blurred_counts.push_n(0.0, cells);
    blur_grid(sums, blurred_sums, width);
    blur_grid(counts, blurred_counts, width);

    var total = 0;
    var change = 0;
    for y in n {
        for x in n {
            let k = image[y * n + x] as i64;
            let smoothed = sample(blurred_sums, width, x, y, k) / sample(blurred_counts, width, x, y, k);
            let rounded = (smoothed + 0.5) as i64;
            total += rounded;
            change += abs(rounded - k);
        }
    }
    print(total, " ", change);
}
