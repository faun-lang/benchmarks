// Dijkstra: find the shortest paths from one node through a random graph with a binary heap.

use std::cmp::Reverse;
use std::collections::BinaryHeap;

const DEGREE: usize = 6;

struct Edge {
    to: u32,
    weight: u32,
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1000);
    let mut seed = 0u64;
    let mut random = || {
        seed = seed
            .wrapping_mul(6364136223846793005)
            .wrapping_add(1442695040888963407);
        (seed >> 32) as u32
    };
    let mut edges = Vec::with_capacity(n * DEGREE);
    for u in 0..n {
        for k in 0..DEGREE {
            let to = if k == 0 {
                (u + 1) % n
            } else {
                random() as usize % n
            };
            edges.push(Edge {
                to: to as u32,
                weight: random() % 1000 + 1,
            });
        }
    }

    let mut distances = vec![u64::MAX; n];
    let mut heap = BinaryHeap::new();
    distances[0] = 0;
    heap.push(Reverse((0, 0)));
    while let Some(Reverse((distance, node))) = heap.pop() {
        // A node is pushed again each time a shorter path to it is found.
        if distance > distances[node] {
            continue;
        }
        for edge in &edges[node * DEGREE..(node + 1) * DEGREE] {
            let to = edge.to as usize;
            let distance = distance + edge.weight as u64;
            if distance < distances[to] {
                distances[to] = distance;
                heap.push(Reverse((distance, to)));
            }
        }
    }

    let sum: u64 = distances.iter().sum();
    let largest = distances.iter().max().unwrap();
    println!("{sum} {largest}");
}
