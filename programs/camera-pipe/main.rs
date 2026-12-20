// Camera pipe: turn a generated Bayer raw image into sharpened 8-bit colour.

// The colour matrix at 3700 K in Q8.8, each row's offset last.
const MATRIX: [[i32; 4]; 3] = [
    [548, -103, 7, -10220],
    [-96, 373, 61, -7254],
    [-30, -260, 882, -5562],
];

fn next_random(state: &mut u64) -> u64 {
    *state = state.wrapping_add(0x9e3779b97f4a7c15);
    let mut z = *state;
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

// Smooth gradients in tiles, mosaiced green-red over blue-green, with noise and hot pixels.
fn generate(n: usize) -> Vec<u16> {
    let mut raw = Vec::with_capacity(n * n);
    let mut state = 0;
    for y in 0..n {
        for x in 0..n {
            let mut base = if x % 2 == y % 2 {
                32 + 768 * y / n
            } else if y % 2 == 0 {
                32 + 768 * x / n
            } else {
                32 + 384 * (x + y) / n
            };
            if (x / 32 + y / 32) % 2 == 1 {
                base += 160;
            }
            let r = next_random(&mut state);
            raw.push(if r >> 54 == 0 {
                1023
            } else {
                (base + (r & 63) as usize) as u16
            });
        }
    }
    raw
}

fn avg(a: i32, b: i32) -> i32 {
    (a + b + 1) / 2
}

// Each raw pixel no brighter than the brightest of its four neighbours of the same colour.
fn suppressed(raw: &[u16], n: usize, x: usize, y: usize) -> u16 {
    let i = y * n + x;
    let brightest = raw[i - 2]
        .max(raw[i + 2])
        .max(raw[i - 2 * n])
        .max(raw[i + 2 * n]);
    raw[i].min(brightest)
}

// Green at red or blue sites, along whichever direction changes least.
fn green(along: u16, along_next: u16, across: u16, across_next: u16) -> u16 {
    let (along, along_next) = (along as i32, along_next as i32);
    let (across, across_next) = (across as i32, across_next as i32);
    if (across - across_next).abs() < (along - along_next).abs() {
        avg(across, across_next) as u16
    } else {
        avg(along, along_next) as u16
    }
}

// Gamma 2 and contrast 50, for black at 25 and white at 1023.
fn make_curve() -> Vec<u8> {
    let b = 2.0 - 2.0f64.sqrt();
    let a = 2.0 - 2.0 * b;
    (0..1024)
        .map(|v| {
            if v <= 25 {
                return 0;
            }
            let g = ((v - 25) as f64 / 998.0).sqrt();
            let z = if g > 0.5 {
                let h = 1.0 - g;
                1.0 - (a * h * h + b * h)
            } else {
                a * g * g + b * g
            };
            (z * 255.0 + 0.5) as u8
        })
        .collect()
}

// Colour-correct a demosaiced pixel and look each channel up in the curve.
fn put(curve: &[u8], out: &mut [u8], r: i32, g: i32, b: i32) {
    for (c, row) in MATRIX.iter().enumerate() {
        let v = (row[3] + row[0] * r + row[1] * g + row[2] * b) >> 8;
        out[c] = curve[v.clamp(0, 1023) as usize];
    }
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1024);
    let raw = generate(n);

    let p = (n - 4) / 2;
    let (mut gr, mut rr) = (vec![0u16; p * p], vec![0u16; p * p]);
    let (mut bb, mut gb) = (vec![0u16; p * p], vec![0u16; p * p]);
    for y in 0..p {
        for x in 0..p {
            let (i, rx, ry) = (y * p + x, 2 * x + 2, 2 * y + 2);
            gr[i] = suppressed(&raw, n, rx, ry);
            rr[i] = suppressed(&raw, n, rx + 1, ry);
            bb[i] = suppressed(&raw, n, rx, ry + 1);
            gb[i] = suppressed(&raw, n, rx + 1, ry + 1);
        }
    }

    let (mut g_r, mut g_b) = (vec![0u16; p * p], vec![0u16; p * p]);
    for y in 1..p - 1 {
        for x in 1..p - 1 {
            let i = y * p + x;
            g_r[i] = green(gb[i - p], gb[i], gr[i + 1], gr[i]);
            g_b[i] = green(gr[i + p], gr[i], gb[i - 1], gb[i]);
        }
    }

    let curve = make_curve();
    let m = n - 12;
    let mut image = vec![0u8; m * m * 3];
    let at = |plane: &[u16], i: usize| plane[i] as i32;
    for y in 2..p - 2 {
        for x in 2..p - 2 {
            let i = y * p + x;
            let r_gr =
                at(&gr, i) - avg(at(&g_r, i), at(&g_r, i - 1)) + avg(at(&rr, i - 1), at(&rr, i));
            let b_gr =
                at(&gr, i) - avg(at(&g_b, i), at(&g_b, i - p)) + avg(at(&bb, i), at(&bb, i - p));
            let r_gb =
                at(&gb, i) - avg(at(&g_r, i), at(&g_r, i + p)) + avg(at(&rr, i), at(&rr, i + p));
            let b_gb =
                at(&gb, i) - avg(at(&g_b, i), at(&g_b, i + 1)) + avg(at(&bb, i), at(&bb, i + 1));

            let down_left = i + p - 1;
            let r_b = if (at(&rr, i) - at(&rr, down_left)).abs()
                < (at(&rr, i - 1) - at(&rr, i + p)).abs()
            {
                at(&g_b, i) - avg(at(&g_r, i), at(&g_r, down_left))
                    + avg(at(&rr, i), at(&rr, down_left))
            } else {
                at(&g_b, i) - avg(at(&g_r, i - 1), at(&g_r, i + p))
                    + avg(at(&rr, i - 1), at(&rr, i + p))
            };
            let up_right = i - p + 1;
            let b_r = if (at(&bb, i) - at(&bb, up_right)).abs()
                < (at(&bb, i + 1) - at(&bb, i - p)).abs()
            {
                at(&g_r, i) - avg(at(&g_b, i), at(&g_b, up_right))
                    + avg(at(&bb, i), at(&bb, up_right))
            } else {
                at(&g_r, i) - avg(at(&g_b, i + 1), at(&g_b, i - p))
                    + avg(at(&bb, i + 1), at(&bb, i - p))
            };

            let top = ((2 * y - 4) * m + 2 * x - 4) * 3;
            let bottom = top + 3 * m;
            put(&curve, &mut image[top..], r_gr, at(&gr, i), b_gr);
            put(&curve, &mut image[top + 3..], at(&rr, i), at(&g_r, i), b_r);
            put(&curve, &mut image[bottom..], r_b, at(&g_b, i), at(&bb, i));
            put(&curve, &mut image[bottom + 3..], r_gb, at(&gb, i), b_gb);
        }
    }

    // Sharpen by the image less its [1 2 1] blur, and sum and hash what comes out.
    let mut sums = [0u64; 3];
    let mut hash: u64 = 0xcbf29ce484222325;
    let pixel = |i: usize| image[i] as i32;
    let blurred = |i: usize| avg(avg(pixel(i - 3 * m), pixel(i + 3 * m)), pixel(i));
    for y in 1..m - 1 {
        for x in 1..m - 1 {
            for c in 0..3 {
                let i = (y * m + x) * 3 + c;
                let unsharp = avg(avg(blurred(i - 3), blurred(i + 3)), blurred(i));
                let v = (2 * pixel(i) - unsharp).clamp(0, 255) as u64;
                sums[c] += v;
                hash = (hash ^ v).wrapping_mul(0x100000001b3);
            }
        }
    }
    println!("{} {} {}", sums[0], sums[1], sums[2]);
    println!("{hash}");
}
