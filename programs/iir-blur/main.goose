// IIR blur: blur a colour image by a first-order recursive filter run down
// and back up its columns, then its rows, after Halide's apps/iir_blur (MIT),
// over a window of a taller image that moves down a row each round.
import std;
import os;

let ROUNDS = 12;

fn next(x: u64) -> u64 {
    var v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

// The plane `src`, `w` by `h`, blurred down its columns into `blur` and
// written transposed into `out`, `h` by `w`.
fn blur_cols_transpose(src: const f32[:], w: i64, h: i64, alpha: f32, blur: f32[:], out: f32[:]) {
    for x in w { blur[x] = src[x]; }
    for y in 1..h {
        for x in w { blur[y * w + x] = (1 - alpha) * blur[(y - 1) * w + x] + alpha * src[y * w + x]; }
    }
    var y = h - 2;
    while y >= 0 {
        for x in w { blur[y * w + x] = (1 - alpha) * blur[(y + 1) * w + x] + alpha * blur[y * w + x]; }
        y -= 1;
    }
    for row in h {
        for x in w { out[x * h + row] = blur[row * w + x]; }
    }
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: iir-blur WIDTH"); }
    let w, ok = parse_int(given[1]);
    guard ok else { abort("usage: iir-blur WIDTH"); }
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
    var blur: f32[>..] = [];
    blur.resize(n, 0.0);
    var across: f32[>..] = [];
    across.resize(n, 0.0);
    var output: f32[>..] = [];
    output.resize(n, 0.0);
    let alpha: f32 = 0.5;
    // Each output value, in millionths, cut to a whole number and summed.
    var checksum = 0;
    for round in ROUNDS {
        for c in 3 {
            let plane = input[c * stride + round * w..c * stride + round * w + n];
            blur_cols_transpose(plane, w, h, alpha, blur, across);
            blur_cols_transpose(across, h, w, alpha, blur, output);
            for v in output { checksum += (v * 1000000.0) as i64; }
        }
    }
    print(w);
    print(checksum);
}
