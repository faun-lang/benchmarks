// Goose's bench/goose/sum.goose at 052dc6f (Apache-2.0), unchanged.
// Control benchmark: a flat array of scalars, scanned repeatedly. Nothing here
// plays to a Goose strength -- the data is fixed-size, contiguous in every
// language, and the loop is the same machine code. A dead heat here is the
// evidence that the harness measures the algorithm and not the toolchain.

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

let N = 4000000;                         // BENCH_N
let PASSES = 8;

fn main() {
    var data: i32[>..] = [];
    var r: u64 = 12345;
    for i in N {
        r = xs_next(r);
        data.push(xs_mod(r, 1000) as i32);
    }
    var total = 0;
    for p in PASSES {
        // The `^ p` keeps the passes from collapsing into one multiply.
        for x in data { total += x ^ p; }
    }
    print(data.len);
    print(total);
}
