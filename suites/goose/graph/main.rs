// Graph: give each of V vertices a growing list of its edges, 8V in all,
// then search breadth first from four vertices and add up the distances.
// After Goose's bench/rust/graph_nested.rs (Apache-2.0), changed to take its
// size as an argument.

const DEG: i64 = 8;
const SOURCES: i64 = 4;

fn xs_next(x: u64) -> u64 {
    let mut v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    v
}

fn xs_mod(x: u64, k: i64) -> i64 {
    (x % k as u64) as i64
}

fn main() {
    let nv: i64 = std::env::args()
        .nth(1)
        .and_then(|vertices| vertices.parse().ok())
        .expect("usage: graph VERTICES");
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
            for &e in &adj[u] {
                let w = e as usize;
                if dist[w] < 0 {
                    dist[w] = d + 1;
                    q.push(w as i32);
                }
            }
        }
    }
    println!("{}", nv + ne);
    println!("{}", total);
}
