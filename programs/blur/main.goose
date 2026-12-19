// Goose's bench/goose/blur.goose at 052dc6f (Apache-2.0), unchanged.
// An image kernel: a 3x3 Gaussian blur over a WxW 8-bit image, ping-ponged
// between two buffers for a number of passes. Flat scalar data, a stencil
// of nine loads per pixel, and nothing for Goose's memory model to win on:
// this row is here to lose, and to measure by how much. Each access is
// `src[y * W + x]` with x and y loop counters, which is what everyone writes
// first. The bounds-check analysis proves all nine from two facts it carries
// into the kernel from its call sites: both buffers are W * W long, which
// `main`'s push loop established, and neither call changes that, since
// `blur` only reads and writes elements. blur_rows.goose is the same kernel
// written over row slices, blur_assert.goose the same with the length fact
// stated inside the kernel, which used to be the only way to reach it.

// xorshift64, from Goose's bench/goose/rng.goose, which every Goose
// benchmark shares, so that every language generates the same input.
fn xs_next(x: u64) -> u64 {
    var v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

// Reduction into [0, k), as C's uint64_t modulo; the result fits an i64.
fn xs_mod(x: u64, k: i64) -> i64 { (x % k as u64) as! i64 }

let W = 2048;                            // BENCH_N
let PASSES = 16;

checkfree fn blur(src: u8[>..]&, dst: u8[>..]&) {
    for y in 1..W - 1 {
        for x in 1..W - 1 {
            let i = y * W + x;
            let s = src[i - W - 1] + src[i - W] as u16 * 2 + src[i - W + 1]
                  + src[i - 1] as u16 * 2 + src[i] as u16 * 4 + src[i + 1] as u16 * 2
                  + src[i + W - 1] + src[i + W] as u16 * 2 + src[i + W + 1];
            dst[i] = (s >> 4) as! u8;
        }
    }
}

fn main() {
    var a: u8[>..] = [];
    var b: u8[>..] = [];
    var r: u64 = 12345;
    for i in W * W {
        r = xs_next(r);
        a.push(xs_mod(r, 256) as! u8);
        b.push(0);
    }
    for p in PASSES / 2 {
        blur(a, b);
        blur(b, a);
    }
    var total = 0;
    for v in a { total += v; }
    print(W);
    print(total);
}
