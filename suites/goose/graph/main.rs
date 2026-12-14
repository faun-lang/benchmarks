// Graph: give each of V vertices a growing list of its edges, 8V in all,
// then search breadth first from four vertices and add up the distances.
// Goose's bench/rust/graph_nested.rs (Apache-2.0): see the suite's README for what differs.
// Incremental adjacency build plus BFS: see bench/goose/graph.goose.
// `Vec<Vec<i32>>` is the first thing anyone writes, in any language: one
// allocation and a 24-byte header per vertex, and the inner vectors grow
// independently.
//
// BFS distances are shortest paths, so the checksum does not depend on the
// order edges come out of the adjacency structure.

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
    let mut adj: Vec<Vec<i32>> = (0..nv).map(|_| Vec::new()).collect();
    for _ in 0..ne {
        r = xs_next(r);
        let u = xs_mod(r, nv) as usize;
        adj[u].push(xs_mod(r >> 24, nv) as i32);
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
            // `adj` is borrowed immutably while `dist` and `q` are mutated:
            // separate locals, so the borrow checker allows the iterator form.
            for &e in &adj[u] {
                let w = e as usize;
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
