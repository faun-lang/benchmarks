// Bilateral grid: smooth a gray image but not across its edges, by gathering
// it into a coarse grid of places and brightnesses, blurring the grid and
// reading each pixel back out of it, after Halide's apps/bilateral_grid
// (MIT), over a window of a taller image that moves down a row each round.
import std;
import os;

let ROUNDS = 12;
// Pixels across a cell of the grid.
let S_SIGMA = 8;
// Cells along the grid's brightness: those a pixel is read from.
let DEPTH = 12;

fn next(x: u64) -> u64 {
    var v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

// Halide's lerp, of a sum of brightnesses and a count at once.
fn lerp(a: f32[2], b: f32[2], t: f32) -> f32[2] { a * (1 - t) + b * t }

// A grid is `gw` by `gh` by DEPTH cells, with two more past each edge for
// the blur, each a sum of brightnesses and a count: the cell at (x, y, z).
fn at(gw: i64, gh: i64, x: i64, y: i64, z: i64) -> i64 {
    ((z + 2) * (gh + 4) + y + 2) * (gw + 4) + x + 2
}

// `src` blurred by 1 4 6 4 1 into `dst`, between cells `step` apart, at
// every cell from (x0, y0, z0) up to (x1, y1, z1).
fn blur(src: const f32[2][:], dst: f32[2][:], gw: i64, gh: i64, step: i64,
        x0: i64, x1: i64, y0: i64, y1: i64, z0: i64, z1: i64) {
    for z in z0..z1 {
        for y in y0..y1 {
            for x in x0..x1 {
                let i = at(gw, gh, x, y, z);
                dst[i] = src[i - 2 * step] + src[i - step] * 4 + src[i] * 6 + src[i + step] * 4
                       + src[i + 2 * step];
            }
        }
    }
}

// `src`, `w` by `h`, smoothed into `out`, using the grids for scratch.
fn bilateral(src: const f32[:], w: i64, h: i64, r_sigma: f32, gw: i64, gh: i64,
             hist: f32[2][:], bz: f32[2][:], bx: f32[2][:], by: f32[2][:], out: f32[:]) {
    for i in hist.len { hist[i] = [0.0, 0.0]; }
    // Each cell gathers the S_SIGMA by S_SIGMA pixels around it, those past
    // an edge taking the edge's.
    for y in -2..gh + 2 {
        for x in -2..gw + 2 {
            for ry in S_SIGMA {
                for rx in S_SIGMA {
                    let px = clamp(x * S_SIGMA + rx - S_SIGMA / 2, 0, w - 1);
                    let py = clamp(y * S_SIGMA + ry - S_SIGMA / 2, 0, h - 1);
                    let val = clamp(src[py * w + px], 0.0, 1.0);
                    let zi = (val * (1 / r_sigma) + 0.5) as i64;
                    hist[at(gw, gh, x, y, zi)] += [val, 1.0];
                }
            }
        }
    }
    let step_y = gw + 4;
    let step_z = step_y * (gh + 4);
    blur(hist, bz, gw, gh, step_z, -2, gw + 2, -2, gh + 2, 0, DEPTH);
    blur(bz, bx, gw, gh, 1, 0, gw, -2, gh + 2, 0, DEPTH);
    blur(bx, by, gw, gh, step_y, 0, gw, 0, gh, 0, DEPTH);
    // Each pixel is the blurred grid between the eight cells around it.
    for y in h {
        for x in w {
            let val = clamp(src[y * w + x], 0.0, 1.0);
            let zv = val * (1 / r_sigma);
            let zi = zv as i64;
            let zf = zv - zi;
            let xf: f32 = (x % S_SIGMA) / (S_SIGMA as f32);
            let yf: f32 = (y % S_SIGMA) / (S_SIGMA as f32);
            let xi = x / S_SIGMA;
            let yi = y / S_SIGMA;
            let result = lerp(lerp(lerp(by[at(gw, gh, xi, yi, zi)], by[at(gw, gh, xi + 1, yi, zi)], xf),
                                   lerp(by[at(gw, gh, xi, yi + 1, zi)], by[at(gw, gh, xi + 1, yi + 1, zi)], xf),
                                   yf),
                              lerp(lerp(by[at(gw, gh, xi, yi, zi + 1)], by[at(gw, gh, xi + 1, yi, zi + 1)], xf),
                                   lerp(by[at(gw, gh, xi, yi + 1, zi + 1)], by[at(gw, gh, xi + 1, yi + 1, zi + 1)], xf),
                                   yf),
                              zf);
            out[y * w + x] = result[0] / result[1];
        }
    }
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: bilateral-grid WIDTH"); }
    let w, ok = parse_int(given[1]);
    guard ok else { abort("usage: bilateral-grid WIDTH"); }
    let h = w;
    // The image is ROUNDS rows taller than a round's window.
    var input: f32[>..] = [];
    var r: u64 = 12345;
    for i in w * (h + ROUNDS) {
        r = next(r);
        input.push((r % 65535 + 1) / 65535.0);
    }
    // Cells reach one past the last pixel's, for reading between them.
    let gw = (w - 1) / S_SIGMA + 2;
    let gh = (h - 1) / S_SIGMA + 2;
    let cells = (gw + 4) * (gh + 4) * (DEPTH + 4);
    var hist: f32[2][>..] = [];
    hist.resize(cells, [0.0, 0.0]);
    var bz: f32[2][>..] = [];
    bz.resize(cells, [0.0, 0.0]);
    var bx: f32[2][>..] = [];
    bx.resize(cells, [0.0, 0.0]);
    var by: f32[2][>..] = [];
    by.resize(cells, [0.0, 0.0]);
    let n = w * h;
    var output: f32[>..] = [];
    output.resize(n, 0.0);
    // Each output value, in millionths, cut to a whole number and summed.
    var checksum = 0;
    for round in ROUNDS {
        bilateral(input[round * w..round * w + n], w, h, 0.1, gw, gh, hist, bz, bx, by, output);
        for v in output { checksum += (v * 1000000.0) as i64; }
    }
    print(w);
    print(checksum);
}
