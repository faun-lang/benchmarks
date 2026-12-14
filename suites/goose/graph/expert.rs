// Graph: lay the 8V edges of V vertices out in one array, each vertex's
// together, by counting them and then filling them in. Then search breadth
// first from four vertices and add up the distances.
// Goose's bench/rust/graph_csr.rs (Apache-2.0): see the suite's README for what differs.
// The same graph built as CSR with the two-pass count-then-fill: the fastest
// and most compact thing a Rust programmer writes, and the most code. Identical
// in shape to bench/goose/graph_csr.goose and to the C++ CSR row.

fn xs_next(x: u64) -> u64 {
    let mut v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

// Reduction into [0, k), as C's uint64_t modulo; the result fits an i64.
fn xs_mod(x: u64, k: i64) -> i64 {
    (x % k as u64) as i64
}

// Matches goose's print(i64) and bench.h's emit(): decimal, one per line.
fn emit(v: i64) {
    println!("{}", v);
}

const DEG: i64 = 8;
const SOURCES: i64 = 4;

fn main() {
    let Some(v) = std::env::args()
        .nth(1)
        .and_then(|n| n.parse::<i64>().ok())
        .filter(|&n| n >= 0)
    else {
        eprintln!("usage: graph SIZE");
        std::process::exit(2);
    };
    let nv = v;
    let ne = nv * DEG;
    let mut r: u64 = 12345;
    let mut esrc: Vec<i32> = vec![0; ne as usize];
    let mut edst: Vec<i32> = vec![0; ne as usize];
    for e in 0..ne as usize {
        r = xs_next(r);
        esrc[e] = xs_mod(r, nv) as i32;
        edst[e] = xs_mod(r >> 24, nv) as i32;
    }
    let mut start: Vec<i32> = vec![0; nv as usize + 1];
    for e in 0..ne as usize {
        start[esrc[e] as usize + 1] += 1;
    }
    for v in 0..nv as usize {
        start[v + 1] += start[v];
    }
    let mut fill = start.clone();
    let mut out: Vec<i32> = vec![0; ne as usize];
    for e in 0..ne as usize {
        let s = esrc[e] as usize;
        out[fill[s] as usize] = edst[e];
        fill[s] += 1;
    }

    let mut dist: Vec<i32> = vec![-1; nv as usize];
    let mut q: Vec<i32> = Vec::with_capacity(nv as usize);
    let mut total: i64 = 0;
    let mut seed: u64 = 999;
    for _ in 0..SOURCES {
        seed = xs_next(seed);
        let src = xs_mod(seed, nv) as usize;
        for d in dist.iter_mut() {
            *d = -1;
        }
        q.clear();
        dist[src] = 0;
        q.push(src as i32);
        let mut qh = 0;
        while qh < q.len() {
            let u = q[qh] as usize;
            qh += 1;
            let d = dist[u];
            total += d as i64;
            for k in start[u]..start[u + 1] {
                let w = out[k as usize] as usize;
                if dist[w] < 0 {
                    dist[w] = d + 1;
                    q.push(w as i32);
                }
            }
        }
    }
    emit(nv + ne);
    emit(total);
}
