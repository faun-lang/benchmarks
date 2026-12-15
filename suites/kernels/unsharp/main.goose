// Unsharp: sharpen a colour image by its difference from a Gaussian blur of
// its gray, after Halide's apps/unsharp (MIT), over a window of a taller
// image that moves down a row each round.
import std;
import os;

let ROUNDS = 16;

// Halide's kernel for a sigma of 1.5, exp(-x^2 / (2 sigma^2)) / (sqrt(2 pi) sigma)
// for x from 0 to 3, worked out in floats.
let KERNEL: f32[4] = [0.265961498, 0.212965325, 0.109340042, 0.0359939747];

fn next(x: u64) -> u64 {
    var v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

// The sharpened image of the colour planes, each `w` by `h`, into `out`,
// using `gray` and `blur_y` for scratch.
fn unsharp(red: const f32[:], green: const f32[:], blue: const f32[:], w: i64, h: i64,
           gray: f32[:], blur_y: f32[:], out: f32[:]) {
    let n = w * h;
    for i in n { gray[i] = 0.299 * red[i] + 0.587 * green[i] + 0.114 * blue[i]; }
    for y in h {
        var rows: i64[7] = [0; 7];
        for d in 7 { rows[d] = clamp(y + d - 3, 0, h - 1) * w; }
        for x in w {
            blur_y[y * w + x] = KERNEL[0] * gray[rows[3] + x]
                              + KERNEL[1] * (gray[rows[2] + x] + gray[rows[4] + x])
                              + KERNEL[2] * (gray[rows[1] + x] + gray[rows[5] + x])
                              + KERNEL[3] * (gray[rows[0] + x] + gray[rows[6] + x]);
        }
    }
    for y in h {
        let row = y * w;
        for x in w {
            var at: i64[7] = [0; 7];
            for d in 7 { at[d] = row + clamp(x + d - 3, 0, w - 1); }
            let blur_x = KERNEL[0] * blur_y[at[3]]
                       + KERNEL[1] * (blur_y[at[2]] + blur_y[at[4]])
                       + KERNEL[2] * (blur_y[at[1]] + blur_y[at[5]])
                       + KERNEL[3] * (blur_y[at[0]] + blur_y[at[6]]);
            let i = row + x;
            let sharpen = 2 * gray[i] - blur_x;
            let ratio = sharpen / gray[i];
            out[i] = ratio * red[i];
            out[n + i] = ratio * green[i];
            out[2 * n + i] = ratio * blue[i];
        }
    }
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: unsharp WIDTH"); }
    let w, ok = parse_int(given[1]);
    guard ok else { abort("usage: unsharp WIDTH"); }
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
    var blur_y: f32[>..] = [];
    blur_y.resize(n, 0.0);
    var output: f32[>..] = [];
    output.resize(3 * n, 0.0);
    // Each output value, in thousandths, cut to a whole number and summed.
    var checksum = 0;
    for round in ROUNDS {
        let red = input[round * w..round * w + n];
        let green = input[stride + round * w..stride + round * w + n];
        let blue = input[2 * stride + round * w..2 * stride + round * w + n];
        unsharp(red, green, blue, w, h, gray, blur_y, output);
        for v in output { checksum += (v * 1000.0) as i64; }
    }
    print(w);
    print(checksum);
}
