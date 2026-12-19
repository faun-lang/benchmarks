// Harris: the Harris corner response of a colour image, after Halide's
// apps/harris (MIT), over a window of a taller image that moves down a row
// each round.

const ROUNDS: usize = 16;

fn next(x: u64) -> u64 {
    let mut x = x;
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    x
}

// The sum of the nine values of `f`, `w` wide, around (x, y).
fn sum3x3(f: &[f32], w: usize, x: usize, y: usize) -> f32 {
    let (above, row, below) = (&f[(y - 1) * w..], &f[y * w..], &f[(y + 1) * w..]);
    above[x - 1]
        + row[x - 1]
        + below[x - 1]
        + above[x]
        + row[x]
        + below[x]
        + above[x + 1]
        + row[x + 1]
        + below[x + 1]
}

struct Scratch {
    gray: Vec<f32>,
    ixx: Vec<f32>,
    iyy: Vec<f32>,
    ixy: Vec<f32>,
}

// The response at each pixel three in from the edge of the colour planes
// `planes`, each `w` by `h`, into `out`.
fn harris(planes: [&[f32]; 3], w: usize, h: usize, s: &mut Scratch, out: &mut [f32]) {
    let [red, green, blue] = planes;
    for i in 0..w * h {
        s.gray[i] = 0.299 * red[i] + 0.587 * green[i] + 0.114 * blue[i];
    }
    let gray = &s.gray;
    for y in 1..h - 1 {
        let (above, row, below) = (&gray[(y - 1) * w..], &gray[y * w..], &gray[(y + 1) * w..]);
        for x in 1..w - 1 {
            let iy = above[x - 1] * (-1.0 / 12.0)
                + below[x - 1] * (1.0 / 12.0)
                + above[x] * (-2.0 / 12.0)
                + below[x] * (2.0 / 12.0)
                + above[x + 1] * (-1.0 / 12.0)
                + below[x + 1] * (1.0 / 12.0);
            let ix = above[x - 1] * (-1.0 / 12.0)
                + above[x + 1] * (1.0 / 12.0)
                + row[x - 1] * (-2.0 / 12.0)
                + row[x + 1] * (2.0 / 12.0)
                + below[x - 1] * (-1.0 / 12.0)
                + below[x + 1] * (1.0 / 12.0);
            let i = y * w + x;
            s.ixx[i] = ix * ix;
            s.iyy[i] = iy * iy;
            s.ixy[i] = ix * iy;
        }
    }
    for y in 3..h - 3 {
        for x in 3..w - 3 {
            let sxx = sum3x3(&s.ixx, w, x, y);
            let syy = sum3x3(&s.iyy, w, x, y);
            let sxy = sum3x3(&s.ixy, w, x, y);
            let det = sxx * syy - sxy * sxy;
            let trace = sxx + syy;
            out[y * w + x] = det - 0.04 * trace * trace;
        }
    }
}

fn main() {
    let w: usize = std::env::args().nth(1).unwrap().parse().unwrap();
    let h = w;
    // Each colour plane is ROUNDS rows taller than a round's window.
    let stride = w * (h + ROUNDS);
    let mut r: u64 = 12345;
    let input: Vec<f32> = (0..3 * stride)
        .map(|_| {
            r = next(r);
            (r % 65535 + 1) as f32 / 65535.0
        })
        .collect();
    let n = w * h;
    let mut scratch = Scratch {
        gray: vec![0.0; n],
        ixx: vec![0.0; n],
        iyy: vec![0.0; n],
        ixy: vec![0.0; n],
    };
    let mut output = vec![0.0f32; n];
    // Each response inside the border, in millionths, cut to a whole number
    // and summed.
    let mut checksum: i64 = 0;
    for round in 0..ROUNDS {
        let plane = |c: usize| &input[c * stride + round * w..][..n];
        harris(
            [plane(0), plane(1), plane(2)],
            w,
            h,
            &mut scratch,
            &mut output,
        );
        for y in 3..h - 3 {
            for x in 3..w - 3 {
                checksum += (output[y * w + x] * 1000000.0) as i64;
            }
        }
    }
    println!("{w}\n{checksum}");
}
