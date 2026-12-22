// Union-find: Kruskal's minimum spanning forest of a random graph, joined by union-find.

struct Edge {
    weight: u64,
    from: usize,
    to: usize,
}

fn next_random(state: &mut u64) -> u64 {
    *state = state.wrapping_add(0x9e3779b97f4a7c15);
    let mut z = *state;
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

/// Path halving: each node passed points to its grandparent.
fn find(parent: &mut [usize], mut x: usize) -> usize {
    while parent[x] != x {
        parent[x] = parent[parent[x]];
        x = parent[x];
    }
    x
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut state = 0;
    let mut edges: Vec<Edge> = (0..4 * n)
        .map(|_| Edge {
            from: (next_random(&mut state) % n as u64) as usize,
            to: (next_random(&mut state) % n as u64) as usize,
            weight: next_random(&mut state) % 1_000_000,
        })
        .collect();
    edges.sort_unstable_by_key(|edge| edge.weight);

    let mut parent: Vec<usize> = (0..n).collect();
    let mut size = vec![1; n];
    let mut total = 0;
    let mut joined = 0;
    for edge in &edges {
        let mut a = find(&mut parent, edge.from);
        let mut b = find(&mut parent, edge.to);
        if a == b {
            continue;
        }
        if size[a] < size[b] {
            std::mem::swap(&mut a, &mut b);
        }
        parent[b] = a;
        size[a] += size[b];
        total += edge.weight;
        joined += 1;
    }
    println!("{total} {joined} {}", n - joined);
}
