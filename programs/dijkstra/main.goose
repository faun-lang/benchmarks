// Dijkstra: find the shortest paths from one node through a random graph with a binary heap.
import std;
import os;

let degree = 6;

struct Edge { to: u32, weight: u32 }

struct Entry { distance: u64, node: i64 }

fn random(seed: u64&) -> u32 {
    seed = seed * 6364136223846793005 + 1442695040888963407;
    return (seed >> 32) as! u32;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: dijkstra N"); }
    var seed: u64 = 0;
    var edges: Edge[>..] = [];
    for u in n {
        for k in degree {
            var to = (u + 1) % n;
            if k > 0 { to = random(seed) % n; }
            edges.push(Edge { to: to as u32, weight: random(seed) % 1000 + 1 });
        }
    }

    var distances: u64[>..] = [];
    distances.push_n(0xffffffffffffffff, n);
    var heap: Entry[>..] = [];
    distances[0] = 0;
    heap.push(Entry { distance: 0, node: 0 });
    while heap.len > 0 {
        let nearest = heap.heap_pop() { a, b => a.distance < b.distance };
        // A node is pushed again each time a shorter path to it is found.
        if nearest.distance > distances[nearest.node] { continue; }
        for edge in edges[nearest.node * degree..(nearest.node + 1) * degree] {
            let distance = nearest.distance + edge.weight;
            if distance < distances[edge.to] {
                distances[edge.to] = distance;
                heap.heap_push(Entry { distance: distance, node: edge.to }) { a, b => a.distance < b.distance };
            }
        }
    }

    var sum: u64 = 0;
    var largest: u64 = 0;
    for distance in distances {
        sum += distance;
        largest = max(largest, distance);
    }
    print(sum, " ", largest);
}
