// Bilateral grid: smooth a gray image but not across its edges, by gathering
// it into a coarse grid of places and brightnesses, blurring the grid and
// reading each pixel back out of it, after Halide's apps/bilateral_grid
// (MIT), over a window of a taller image that moves down a row each round.

const ROUNDS: usize = 12;
// Pixels across a cell of the grid.
const S_SIGMA: i64 = 8;
// Cells along the grid's brightness: those a pixel is read from.
const DEPTH: i64 = 12;

fn next(x: u64) -> u64 {
    let mut x = x;
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    x
}

fn lerp(a: f32, b: f32, t: f32) -> f32 {
    a * (1.0 - t) + b * t
}

// A grid is `gw` by `gh` by DEPTH cells, with two more past each edge for
// the blur, each a sum of brightnesses and a count.
struct Grid {
    gw: i64,
    gh: i64,
    cells: Vec<[f32; 2]>,
}

impl Grid {
    fn new(gw: i64, gh: i64) -> Grid {
        let cells = vec![[0.0; 2]; ((gw + 4) * (gh + 4) * (DEPTH + 4)) as usize];
        Grid { gw, gh, cells }
    }

    fn at(&self, x: i64, y: i64, z: i64) -> usize {
        (((z + 2) * (self.gh + 4) + y + 2) * (self.gw + 4) + x + 2) as usize
    }
}

// `src` blurred by 1 4 6 4 1 into `dst`, between cells `step` apart, at
// every cell from `from` up to `to`.
fn blur(src: &Grid, dst: &mut Grid, step: usize, from: (i64, i64, i64), to: (i64, i64, i64)) {
    for z in from.2..to.2 {
        for y in from.1..to.1 {
            for x in from.0..to.0 {
                let i = src.at(x, y, z);
                for c in 0..2 {
                    dst.cells[i][c] = src.cells[i - 2 * step][c]
                        + src.cells[i - step][c] * 4.0
                        + src.cells[i][c] * 6.0
                        + src.cells[i + step][c] * 4.0
                        + src.cells[i + 2 * step][c];
                }
            }
        }
    }
}

// `input`, `w` by `h`, smoothed into `out`, using the grids for scratch.
fn bilateral(input: &[f32], w: i64, h: i64, r_sigma: f32, grids: &mut [Grid; 4], out: &mut [f32]) {
    let [hist, bz, bx, by] = grids;
    let (gw, gh) = (hist.gw, hist.gh);
    hist.cells.fill([0.0; 2]);
    // Each cell gathers the S_SIGMA by S_SIGMA pixels around it, those past
    // an edge taking the edge's.
    for y in -2..gh + 2 {
        for x in -2..gw + 2 {
            for ry in 0..S_SIGMA {
                for rx in 0..S_SIGMA {
                    let px = (x * S_SIGMA + rx - S_SIGMA / 2).clamp(0, w - 1);
                    let py = (y * S_SIGMA + ry - S_SIGMA / 2).clamp(0, h - 1);
                    let val = input[(py * w + px) as usize].clamp(0.0, 1.0);
                    let zi = (val * (1.0 / r_sigma) + 0.5) as i64;
                    let i = hist.at(x, y, zi);
                    hist.cells[i][0] += val;
                    hist.cells[i][1] += 1.0;
                }
            }
        }
    }
    let step_y = (gw + 4) as usize;
    let step_z = step_y * (gh + 4) as usize;
    blur(hist, bz, step_z, (-2, -2, 0), (gw + 2, gh + 2, DEPTH));
    blur(bz, bx, 1, (0, -2, 0), (gw, gh + 2, DEPTH));
    blur(bx, by, step_y, (0, 0, 0), (gw, gh, DEPTH));
    // Each pixel is the blurred grid between the eight cells around it.
    for y in 0..h {
        for x in 0..w {
            let val = input[(y * w + x) as usize].clamp(0.0, 1.0);
            let zv = val * (1.0 / r_sigma);
            let zi = zv as i64;
            let zf = zv - zi as f32;
            let xf = (x % S_SIGMA) as f32 / S_SIGMA as f32;
            let yf = (y % S_SIGMA) as f32 / S_SIGMA as f32;
            let (xi, yi) = (x / S_SIGMA, y / S_SIGMA);
            let g = |x, y, z, c: usize| by.cells[by.at(x, y, z)][c];
            let result = |c| {
                lerp(
                    lerp(
                        lerp(g(xi, yi, zi, c), g(xi + 1, yi, zi, c), xf),
                        lerp(g(xi, yi + 1, zi, c), g(xi + 1, yi + 1, zi, c), xf),
                        yf,
                    ),
                    lerp(
                        lerp(g(xi, yi, zi + 1, c), g(xi + 1, yi, zi + 1, c), xf),
                        lerp(g(xi, yi + 1, zi + 1, c), g(xi + 1, yi + 1, zi + 1, c), xf),
                        yf,
                    ),
                    zf,
                )
            };
            out[(y * w + x) as usize] = result(0) / result(1);
        }
    }
}

fn main() {
    let w: i64 = std::env::args().nth(1).unwrap().parse().unwrap();
    let h = w;
    // The image is ROUNDS rows taller than a round's window.
    let mut r: u64 = 12345;
    let input: Vec<f32> = (0..w as usize * (h as usize + ROUNDS))
        .map(|_| {
            r = next(r);
            (r % 65535 + 1) as f32 / 65535.0
        })
        .collect();
    // Cells reach one past the last pixel's, for reading between them.
    let (gw, gh) = ((w - 1) / S_SIGMA + 2, (h - 1) / S_SIGMA + 2);
    let mut grids = [0; 4].map(|_| Grid::new(gw, gh));
    let n = (w * h) as usize;
    let mut output = vec![0.0f32; n];
    // Each output value, in millionths, cut to a whole number and summed.
    let mut checksum: i64 = 0;
    for round in 0..ROUNDS {
        let window = &input[round * w as usize..][..n];
        bilateral(window, w, h, 0.1, &mut grids, &mut output);
        for v in &output {
            checksum += (v * 1000000.0) as i64;
        }
    }
    println!("{w}\n{checksum}");
}
