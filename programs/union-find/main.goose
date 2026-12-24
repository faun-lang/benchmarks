// Union-find: Kruskal's minimum spanning forest of a random graph, joined by union-find.
import std;
import os;

struct Edge { weight: u64, from: u32, to: u32 }

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// Path halving: each node passed points to its grandparent.
fn find(parent: u32[:], start: u32) -> u32 {
    var x = start;
    while parent[x] != x {
        parent[x] = parent[parent[x]];
        x = parent[x];
    }
    return x;
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: union-find N"); }
    var state: u64 = 0;
    var edges: Edge[>..] = [];
    for i in 4 * n {
        let from = (next_random(state) % n as u64) as u32;
        let to = (next_random(state) % n as u64) as u32;
        edges.push(Edge { weight: next_random(state) % 1000000, from: from, to: to });
    }
    sort(edges) { a, b => a.weight < b.weight };

    var parent: u32[>..] = [];
    var size: u32[>..] = [];
    for v in n {
        parent.push(v as u32);
        size.push(1);
    }
    var total: u64 = 0;
    var joined = 0;
    for edge in edges {
        var a = find(parent, edge.from);
        var b = find(parent, edge.to);
        if a == b { continue; }
        if size[a] < size[b] { swap(a, b); }
        parent[b] = a;
        size[a] += size[b];
        total += edge.weight;
        joined++;
    }
    print(total, " ", joined, " ", n - joined);
}
