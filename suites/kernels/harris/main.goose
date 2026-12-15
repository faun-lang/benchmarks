// Harris: the Harris corner response of a colour image, after Halide's
// apps/harris (MIT), over a window of a taller image that moves down a row
// each round.
import std;
import os;

let ROUNDS = 16;

fn next(x: u64) -> u64 {
    var v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

// The sum of the nine values of `f`, `w` wide, around (x, y).
fn sum3x3(f: const f32[:], w: i64, x: i64, y: i64) -> f32 {
    let above = (y - 1) * w;
    let row = y * w;
    let below = (y + 1) * w;
    f[above + x - 1] + f[row + x - 1] + f[below + x - 1] + f[above + x] + f[row + x]
        + f[below + x] + f[above + x + 1] + f[row + x + 1] + f[below + x + 1]
}

// The response at each pixel three in from the edge of the colour planes,
// each `w` by `h`, into `out`, using the rest for scratch.
fn harris(red: const f32[:], green: const f32[:], blue: const f32[:], w: i64, h: i64,
          gray: f32[:], ixx: f32[:], iyy: f32[:], ixy: f32[:], out: f32[:]) {
    for i in w * h { gray[i] = 0.299 * red[i] + 0.587 * green[i] + 0.114 * blue[i]; }
    for y in 1..h - 1 {
        let above = (y - 1) * w;
        let row = y * w;
        let below = (y + 1) * w;
        for x in 1..w - 1 {
            let iy = gray[above + x - 1] * (-1.0 / 12) + gray[below + x - 1] * (1.0 / 12)
                   + gray[above + x] * (-2.0 / 12) + gray[below + x] * (2.0 / 12)
                   + gray[above + x + 1] * (-1.0 / 12) + gray[below + x + 1] * (1.0 / 12);
            let ix = gray[above + x - 1] * (-1.0 / 12) + gray[above + x + 1] * (1.0 / 12)
                   + gray[row + x - 1] * (-2.0 / 12) + gray[row + x + 1] * (2.0 / 12)
                   + gray[below + x - 1] * (-1.0 / 12) + gray[below + x + 1] * (1.0 / 12);
            ixx[row + x] = ix * ix;
            iyy[row + x] = iy * iy;
            ixy[row + x] = ix * iy;
        }
    }
    for y in 3..h - 3 {
        for x in 3..w - 3 {
            let sxx = sum3x3(ixx, w, x, y);
            let syy = sum3x3(iyy, w, x, y);
            let sxy = sum3x3(ixy, w, x, y);
            let det = sxx * syy - sxy * sxy;
            let trace = sxx + syy;
            out[y * w + x] = det - 0.04 * trace * trace;
        }
    }
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: harris WIDTH"); }
    let w, ok = parse_int(given[1]);
    guard ok else { abort("usage: harris WIDTH"); }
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
    var gray: f32[>..] = [];
    gray.resize(n, 0.0);
    var ixx: f32[>..] = [];
    ixx.resize(n, 0.0);
    var iyy: f32[>..] = [];
    iyy.resize(n, 0.0);
    var ixy: f32[>..] = [];
    ixy.resize(n, 0.0);
    var output: f32[>..] = [];
    output.resize(n, 0.0);
    // Each response inside the border, in millionths, cut to a whole number
    // and summed.
    var checksum = 0;
    for round in ROUNDS {
        let red = input[round * w..round * w + n];
        let green = input[stride + round * w..stride + round * w + n];
        let blue = input[2 * stride + round * w..2 * stride + round * w + n];
        harris(red, green, blue, w, h, gray, ixx, iyy, ixy, output);
        for y in 3..h - 3 {
            for x in 3..w - 3 { checksum += (output[y * w + x] * 1000000.0) as i64; }
        }
    }
    print(w);
    print(checksum);
}
