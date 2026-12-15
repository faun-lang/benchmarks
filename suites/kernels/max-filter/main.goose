// Max filter: the brightest value within a circle of radius 26 around each
// pixel of a colour image, after Halide's apps/max_filter (MIT), over a
// window of a taller image that moves down a row each round.
import std;
import os;

let ROUNDS = 2;
let RADIUS = 26;
// The halvings of the tallest column a pixel looks along: ceil(log2(RADIUS)) + 1.
let SLICES = 6;
// Rows each slice keeps above the image.
let TOP = RADIUS + 1;

// A column across the circle: the rows above and below the pixel to read,
// and the slice to read them from, which together span the circle's height
// there.
struct Column { dx: i64, first: i64, second: i64, slice: i64 }

fn next(x: u64) -> u64 {
    var v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

// The plane `src`, `w` by `h`, filtered into `out`. `levels` holds SLICES
// planes, each `w` wide, from TOP rows above the image to its last row;
// slice t holds the brightest of each 2^t rows going down.
fn max_filter(src: const f32[:], w: i64, h: i64, levels: f32[:], out: f32[:]) {
    let rows = TOP + h;
    for row in rows {
        let y = clamp(row - TOP, 0, h - 1);
        for x in w { levels[row * w + x] = src[y * w + x]; }
    }
    for t in 1..SLICES {
        let last = (t - 1) * rows * w;
        let slice = t * rows * w;
        for row in rows {
            // Rows past the last are the last, in every slice.
            let below = min(row + (1 << (t - 1)), rows - 1);
            for x in w {
                levels[slice + row * w + x] = max(levels[last + row * w + x], levels[last + below * w + x]);
            }
        }
    }
    var columns: Column[>..] = [];
    for dx in -RADIUS..RADIUS + 1 {
        var height = 0;
        for dy in RADIUS + 1 {
            if ((dx * dx + dy * dy) as f32) < (RADIUS + 0.25) * (RADIUS + 0.25) { height += 1; }
        }
        let t = clamp(height, 0, RADIUS + 1);
        // floor(log2(2t + 1))
        let slice = clamp(ilog2(2 * t + 1), 0, SLICES);
        let second = t + 1 - clamp(1 << slice, 0, 2 * RADIUS);
        columns.push(Column { dx: dx, first: -t, second: second, slice: slice });
    }
    for y in h {
        for x in w {
            var best: f32 = 0;
            for c in columns {
                let at = clamp(x + c.dx, 0, w - 1);
                let slice = c.slice * rows * w;
                let a = levels[slice + (y + TOP + c.first) * w + at];
                let b = levels[slice + (y + TOP + c.second) * w + at];
                best = max(best, max(a, b));
            }
            out[y * w + x] = best;
        }
    }
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: max-filter WIDTH"); }
    let w, ok = parse_int(given[1]);
    guard ok else { abort("usage: max-filter WIDTH"); }
    let h = w;
    // Each colour plane is ROUNDS rows taller than a round's window.
    let stride = w * (h + ROUNDS);
    let n = w * h;
    var input: f32[>..] = [];
    var r: u64 = 12345;
    for i in 3 * stride {
        r = next(r);
        input.push((r % 65535 + 1) / 65535.0);
    }
    var levels: f32[>..] = [];
    levels.resize(SLICES * (TOP + h) * w, 0.0);
    var output: f32[>..] = [];
    output.resize(n, 0.0);
    // The sum of every output value, in 65535ths, cut to a whole number.
    var checksum = 0;
    for round in ROUNDS {
        for c in 3 {
            max_filter(input[c * stride + round * w..c * stride + round * w + n], w, h, levels, output);
            for v in output { checksum += (v * 65535.0) as i64; }
        }
    }
    print(w);
    print(checksum);
}
