// Union-find: Kruskal's minimum spanning forest of a random graph, joined by union-find.

struct Edge {
    weight: u64,
    from: u32,
    to: u32,
}

fn next_random(state: &mut u64) -> u64 {
    *state = state.wrapping_add(0x9e3779b97f4a7c15);
    let mut z = *state;
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    z ^ (z >> 31)
}

/// Path halving: each node passed points to its grandparent.
fn find(parent: &mut [u32], mut x: u32) -> u32 {
    while parent[x as usize] != x {
        parent[x as usize] = parent[parent[x as usize] as usize];
        x = parent[x as usize];
    }
    x
}

fn main() {
    let n: u32 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut state = 0;
    let mut edges: Vec<Edge> = (0..4 * n)
        .map(|_| Edge {
            from: (next_random(&mut state) % n as u64) as u32,
            to: (next_random(&mut state) % n as u64) as u32,
            weight: next_random(&mut state) % 1_000_000,
        })
        .collect();
    edges.sort_unstable_by_key(|edge| edge.weight);

    let mut parent: Vec<u32> = (0..n).collect();
    let mut size = vec![1u32; n as usize];
    let mut total = 0;
    let mut joined = 0;
    for edge in &edges {
        let mut a = find(&mut parent, edge.from);
        let mut b = find(&mut parent, edge.to);
        if a == b {
            continue;
        }
        if size[a as usize] < size[b as usize] {
            std::mem::swap(&mut a, &mut b);
        }
        parent[b as usize] = a;
        size[a as usize] += size[b as usize];
        total += edge.weight;
        joined += 1;
    }
    println!("{total} {joined} {}", n - joined);
}
