// Histogram: equalize the brightness of a colour image of bytes by its
// histogram, keeping its colour, after Halide's apps/hist (MIT), over a
// window of a taller image that moves down a row each round.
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

// The colour planes, each `w` by `h`, equalized into `out`, using `luma`
// for scratch.
fn equalize(red: const u8[:], green: const u8[:], blue: const u8[:], w: i64, h: i64,
            luma: f32[:], out: u8[:]) {
    let n = w * h;
    var hist: i32[256] = [0; 256];
    for i in n {
        luma[i] = 0.299 * red[i] + 0.587 * green[i] + 0.114 * blue[i];
        hist[clamp(luma[i], 0.0, 255.0) as i64] += 1;
    }
    var cdf: i32[256] = [0; 256];
    cdf[0] = hist[0];
    for b in 1..256 { cdf[b] = cdf[b - 1] + hist[b]; }
    let scale: f32 = 255.0 / (h * w);
    for i in n {
        let y = luma[i];
        let cr = (red[i] - y) * 0.713 + 128;
        let cb = (blue[i] - y) * 0.564 + 128;
        let eq = clamp(cdf[clamp(y, 0.0, 255.0) as u8] * scale, 0.0, 255.0);
        out[i] = clamp(eq + (cr - 128) * 1.4, 0.0, 255.0) as u8;
        out[n + i] = clamp(eq - 0.343 * (cb - 128) - 0.711 * (cr - 128), 0.0, 255.0) as u8;
        out[2 * n + i] = clamp(eq + 1.765 * (cb - 128), 0.0, 255.0) as u8;
    }
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: histogram WIDTH"); }
    let w, ok = parse_int(given[1]);
    guard ok else { abort("usage: histogram WIDTH"); }
    let h = w;
    // Each colour plane is ROUNDS rows taller than a round's window.
    let stride = w * (h + ROUNDS);
    let n = w * h;
    var input: u8[>..] = [];
    var r: u64 = 12345;
    for i in 3 * stride {
        r = next(r);
        input.push((r % 256) as u8);
    }
    var luma: f32[>..] = [];
    luma.resize(n, 0.0);
    var output: u8[>..] = [];
    output.resize(3 * n, 0);
    // The sum of every byte of every round's output.
    var checksum = 0;
    for round in ROUNDS {
        let red = input[round * w..round * w + n];
        let green = input[stride + round * w..stride + round * w + n];
        let blue = input[2 * stride + round * w..2 * stride + round * w + n];
        equalize(red, green, blue, w, h, luma, output);
        for v in output { checksum += v; }
    }
    print(w);
    print(checksum);
}
