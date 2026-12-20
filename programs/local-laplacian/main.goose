// Local Laplacian: bring out an image's detail with Laplacian pyramids at eight intensity levels.
import std;
import os;

let LEVELS = 8;
let DEPTH = 8;

// SplitMix64.
fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// The other coarse pixel that fine pixel `i` lies between: the next for an odd `i`, the one before for an even one.
fn far(i: i64) -> i64 {
    return if i % 2 == 1 { i / 2 + 1 } else { i / 2 - 1 };
}

// An image `n` across, filtered by [1 3 3 1] / 8 down its columns and then along its rows, keeping every other pixel.
fn downsample(f: f64[:], n: i64, out: f64[>..]&) {
    let m = (n + 1) / 2;
    var rows: f64[>..] = [];
    for y in m {
        let a = clamp(2 * y - 1, 0, n - 1) * n;
        let b = clamp(2 * y, 0, n - 1) * n;
        let c = clamp(2 * y + 1, 0, n - 1) * n;
        let d = clamp(2 * y + 2, 0, n - 1) * n;
        for x in n { rows.push((f[a + x] + 3.0 * (f[b + x] + f[c + x]) + f[d + x]) / 8.0); }
    }
    for y in m {
        let row = y * n;
        for x in m {
            out.push((rows[row + clamp(2 * x - 1, 0, n - 1)] + 3.0 * (rows[row + clamp(2 * x, 0, n - 1)] + rows[row + clamp(2 * x + 1, 0, n - 1)])
                + rows[row + clamp(2 * x + 2, 0, n - 1)]) / 8.0);
        }
    }
}

// An image `m` across, stretched to `n` across along its rows and then down its columns.
fn upsample(c: f64[:], m: i64, n: i64, out: f64[>..]&) {
    var rows: f64[>..] = [];
    for y in m {
        for x in n { rows.push(0.75 * c[y * m + x / 2] + 0.25 * c[y * m + clamp(far(x), 0, m - 1)]); }
    }
    for y in n {
        for x in n { out.push(0.75 * rows[y / 2 * n + x] + 0.25 * rows[clamp(far(y), 0, m - 1) * n + x]); }
    }
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: local-laplacian N"); }
    // Each pyramid keeps its levels one after another in one array, level j from starts[j].
    var sizes: i64[8] = [0; 8];
    var starts: i64[9] = [0; 9];
    sizes[0] = n;
    for j in 1..DEPTH { sizes[j] = (sizes[j - 1] + 1) / 2; }
    for j in DEPTH { starts[j + 1] = starts[j] + sizes[j] * sizes[j]; }

    var input: f64[>..] = [];
    var state: u64 = 42;
    for y in n {
        for x in n {
            let noise = (next_random(state) >> 11) as f64 / 9007199254740992.0;
            input.push(0.75 * ((x + y) as f64 / (2 * n) as f64) + 0.25 * noise);
        }
    }
    for j in 1..DEPTH {
        var level: f64[>..] = [];
        downsample(input[starts[j - 1]..starts[j]], sizes[j - 1], level);
        input.append(level);
    }

    let span = 256 * (LEVELS - 1);
    var remap: f64[>..] = [];
    for i in 2 * span + 1 {
        let t = (i - span) as f64 / 256.0;
        remap.push(t / (1.0 + t * t) / (LEVELS - 1) as f64);
    }

    var output: f64[>..] = [];
    output.resize(starts[DEPTH], 0.0);
    for k in LEVELS {
        var g: f64[>..] = [];
        for v in input[..n * n] { g.push(v + remap[(v * (LEVELS - 1) as f64 * 256.0) as i64 + 256 * (LEVELS - 1 - k)]); }
        for j in DEPTH {
            var up: f64[>..] = [];
            if j + 1 < DEPTH {
                var coarse: f64[>..] = [];
                downsample(g[starts[j]..starts[j + 1]], sizes[j], coarse);
                g.append(coarse);
                upsample(g[starts[j + 1]..starts[j + 2]], sizes[j + 1], sizes[j], up);
            }
            for i in sizes[j] * sizes[j] {
                var detail = g[starts[j] + i];
                if j + 1 < DEPTH { detail -= up[i]; }
                let level = input[starts[j] + i] * (LEVELS - 1) as f64;
                let low = min(level as i64, LEVELS - 2);
                let above = level - low as f64;
                if k == low {
                    output[starts[j] + i] += (1.0 - above) * detail;
                } else if k == low + 1 {
                    output[starts[j] + i] += above * detail;
                }
            }
        }
    }

    for jj in DEPTH - 1 {
        let j = DEPTH - 2 - jj;
        var up: f64[>..] = [];
        upsample(output[starts[j + 1]..starts[j + 2]], sizes[j + 1], sizes[j], up);
        for i in sizes[j] * sizes[j] { output[starts[j] + i] += up[i]; }
    }

    var sum = 0;
    for v in output[..n * n] { sum += (clamp(v, 0.0, 1.0) * 255.0 + 0.5) as i64; }
    print(sum);
}
