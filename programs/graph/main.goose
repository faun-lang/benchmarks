// Graph: add random edges to a graph one at a time, then search it breadth first from a few vertices.
import std;
import os;

let edges_per_vertex = 4;
let sources = 4;

// SplitMix64, reduced below `n`.
fn random(seed: u64&, n: i64) -> i64 {
    seed += 0x9e3779b97f4a7c15;
    var z = seed;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return ((z ^ z >> 31) % n as u64) as! i64;
}

fn add(first: i32[>..]&, to: u32[>..]&, next: i32[>..]&, from: i64, neighbour: i64) {
    to.push(neighbour as u32);
    next.push(first[from]);
    first[from] = (to.len - 1) as i32;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: graph N"); }
    var seed: u64 = 0;
    // Each vertex's neighbours are a list linked through `next`, newest first,
    // since Goose's growable arrays cannot nest.
    var first: i32[>..] = [];
    first.push_n(-1, n);
    var to: u32[>..] = [];
    var next: i32[>..] = [];
    for i in n * edges_per_vertex {
        let a = random(seed, n);
        let b = random(seed, n);
        add(first, to, next, a, b);
        add(first, to, next, b, a);
    }

    var distances: i32[>..] = [];
    distances.push_n(-1, n);
    var queue: u32[>..] = [];
    for s in sources {
        let source = random(seed, n);
        fill(distances, -1);
        distances[source] = 0;
        queue.clear();
        queue.push(source as u32);
        var head = 0;
        var total = 0;
        while head < queue.len {
            let vertex = queue[head];
            head++;
            total += distances[vertex];
            var edge = first[vertex];
            while edge >= 0 {
                let neighbour = to[edge];
                if distances[neighbour] < 0 {
                    distances[neighbour] = distances[vertex] + 1;
                    queue.push(neighbour);
                }
                edge = next[edge];
            }
        }
        print(queue.len, " ", total);
    }
}
