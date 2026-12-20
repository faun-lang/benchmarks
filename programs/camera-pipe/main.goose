// Camera pipe: turn a generated Bayer raw image into sharpened 8-bit colour.
import std;
import math;
import os;

// The colour matrix at 3700 K in Q8.8, a row of four for each channel, its offset last.
let MATRIX: i64[12] = [
    548, -103, 7, -10220,
    -96, 373, 61, -7254,
    -30, -260, 882, -5562,
];

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// Smooth gradients in tiles, mosaiced green-red over blue-green, with noise and hot pixels.
fn generate(raw: u16[>..]&, n: i64) {
    var state: u64 = 0;
    for y in n {
        for x in n {
            var base = 0;
            if x % 2 == y % 2 {
                base = 32 + 768 * y / n;
            } else if y % 2 == 0 {
                base = 32 + 768 * x / n;
            } else {
                base = 32 + 384 * (x + y) / n;
            }
            if (x / 32 + y / 32) % 2 == 1 { base += 160; }
            let r = next_random(state);
            if r >> 54 == 0 {
                raw.push(1023);
            } else {
                raw.push((base + (r & 63) as i64) as u16);
            }
        }
    }
}

fn avg(a: i64, b: i64) -> i64 {
    return (a + b + 1) / 2;
}

// Each raw pixel no brighter than the brightest of its four neighbours of the same colour.
fn suppressed(raw: u16[:], n: i64, x: i64, y: i64) -> u16 {
    let i = y * n + x;
    let brightest = max(max(raw[i - 2], raw[i + 2]), max(raw[i - 2 * n], raw[i + 2 * n]));
    return min(raw[i], brightest);
}

// Green at red or blue sites, along whichever direction changes least.
fn green(along: i64, along_next: i64, across: i64, across_next: i64) -> u16 {
    if abs(across - across_next) < abs(along - along_next) { return avg(across, across_next) as u16; }
    return avg(along, along_next) as u16;
}

// Gamma 2 and contrast 50, for black at 25 and white at 1023.
fn make_curve(curve: u8[>..]&) {
    let b = 2.0 - sqrt(2.0);
    let a = 2.0 - 2.0 * b;
    curve.resize(1024, 0);
    for v in 26..1024 {
        let g = sqrt((v - 25) as f64 / 998.0);
        var z = a * g * g + b * g;
        if g > 0.5 {
            let h = 1.0 - g;
            z = 1.0 - (a * h * h + b * h);
        }
        curve[v] = (z * 255.0 + 0.5) as u8;
    }
}

// Colour-correct a demosaiced pixel and look each channel up in the curve.
fn put(curve: u8[:], image: u8[:], at: i64, r: i64, g: i64, b: i64) {
    for c in 3 {
        let v = (MATRIX[4 * c + 3] + MATRIX[4 * c] * r + MATRIX[4 * c + 1] * g + MATRIX[4 * c + 2] * b) >> 8;
        image[at + c] = curve[clamp(v, 0, 1023)];
    }
}

// A pixel blurred [1 2 1] with those above and below it.
fn blurred(image: u8[:], m: i64, i: i64) -> i64 {
    return avg(avg(image[i - 3 * m], image[i + 3 * m]), image[i]);
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: camera-pipe N"); }
    var raw: u16[>..] = [];
    generate(raw, n);

    let p = (n - 4) / 2;
    var gr: u16[>..] = [];
    var rr: u16[>..] = [];
    var bb: u16[>..] = [];
    var gb: u16[>..] = [];
    for y in p {
        for x in p {
            let rx = 2 * x + 2;
            let ry = 2 * y + 2;
            gr.push(suppressed(raw, n, rx, ry));
            rr.push(suppressed(raw, n, rx + 1, ry));
            bb.push(suppressed(raw, n, rx, ry + 1));
            gb.push(suppressed(raw, n, rx + 1, ry + 1));
        }
    }

    var g_r: u16[>..] = [];
    var g_b: u16[>..] = [];
    g_r.resize(p * p, 0);
    g_b.resize(p * p, 0);
    for y in 1..p - 1 {
        for x in 1..p - 1 {
            let i = y * p + x;
            g_r[i] = green(gb[i - p], gb[i], gr[i + 1], gr[i]);
            g_b[i] = green(gr[i + p], gr[i], gb[i - 1], gb[i]);
        }
    }

    var curve: u8[>..] = [];
    make_curve(curve);
    let m = n - 12;
    var image: u8[>..] = [];
    image.resize(m * m * 3, 0);
    for y in 2..p - 2 {
        for x in 2..p - 2 {
            let i = y * p + x;
            let r_gr = gr[i] - avg(g_r[i], g_r[i - 1]) + avg(rr[i - 1], rr[i]);
            let b_gr = gr[i] - avg(g_b[i], g_b[i - p]) + avg(bb[i], bb[i - p]);
            let r_gb = gb[i] - avg(g_r[i], g_r[i + p]) + avg(rr[i], rr[i + p]);
            let b_gb = gb[i] - avg(g_b[i], g_b[i + 1]) + avg(bb[i], bb[i + 1]);

            let down_left = i + p - 1;
            var r_b = g_b[i] - avg(g_r[i], g_r[down_left]) + avg(rr[i], rr[down_left]);
            if abs(rr[i] as i64 - rr[down_left]) >= abs(rr[i - 1] as i64 - rr[i + p]) {
                r_b = g_b[i] - avg(g_r[i - 1], g_r[i + p]) + avg(rr[i - 1], rr[i + p]);
            }
            let up_right = i - p + 1;
            var b_r = g_r[i] - avg(g_b[i], g_b[up_right]) + avg(bb[i], bb[up_right]);
            if abs(bb[i] as i64 - bb[up_right]) >= abs(bb[i + 1] as i64 - bb[i - p]) {
                b_r = g_r[i] - avg(g_b[i + 1], g_b[i - p]) + avg(bb[i + 1], bb[i - p]);
            }

            let top = ((2 * y - 4) * m + 2 * x - 4) * 3;
            let bottom = top + 3 * m;
            put(curve, image, top, r_gr, gr[i], b_gr);
            put(curve, image, top + 3, rr[i], g_r[i], b_r);
            put(curve, image, bottom, r_b, g_b[i], bb[i]);
            put(curve, image, bottom + 3, r_gb, gb[i], b_gb);
        }
    }

    // Sharpen by the image less its [1 2 1] blur, and sum and hash what comes out.
    var sums: u64[3] = [0; 3];
    var hash: u64 = 0xcbf29ce484222325;
    for y in 1..m - 1 {
        for x in 1..m - 1 {
            for c in 3 {
                let i = (y * m + x) * 3 + c;
                let unsharp = avg(avg(blurred(image, m, i - 3), blurred(image, m, i + 3)), blurred(image, m, i));
                let v = clamp(2 * (image[i] as i64) - unsharp, 0, 255) as u64;
                sums[c] += v;
                hash = (hash ^ v) * 0x100000001b3;
            }
        }
    }
    print(sums[0], " ", sums[1], " ", sums[2]);
    print(hash);
}
