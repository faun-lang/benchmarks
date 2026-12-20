// Graph: add random edges to a graph one at a time, then search it breadth first from a few vertices.

use std::collections::VecDeque;

const EDGES_PER_VERTEX: usize = 4;
const SOURCES: usize = 4;

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    // SplitMix64, reduced below n.
    let mut seed = 0u64;
    let mut random = || {
        seed = seed.wrapping_add(0x9e3779b97f4a7c15);
        let mut z = seed;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
        (z ^ (z >> 31)) as usize % n
    };
    let mut graph: Vec<Vec<u32>> = vec![Vec::new(); n];
    for _ in 0..n * EDGES_PER_VERTEX {
        let (a, b) = (random(), random());
        graph[a].push(b as u32);
        graph[b].push(a as u32);
    }

    let mut distances = vec![-1i32; n];
    let mut queue = VecDeque::with_capacity(n);
    for _ in 0..SOURCES {
        let source = random();
        distances.fill(-1);
        distances[source] = 0;
        queue.push_back(source);
        let mut reached = 0;
        let mut total = 0u64;
        while let Some(vertex) = queue.pop_front() {
            reached += 1;
            total += distances[vertex] as u64;
            for &next in &graph[vertex] {
                let next = next as usize;
                if distances[next] < 0 {
                    distances[next] = distances[vertex] + 1;
                    queue.push_back(next);
                }
            }
        }
        println!("{reached} {total}");
    }
}
