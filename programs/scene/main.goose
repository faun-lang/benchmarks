// Scene: move nodes of a tree that turn and shift what is under them, placing every node anew each frame.
import std;
import math;
import os;

let FRAMES = 100;
let MOVES = 100;

// A turn by the angle whose cosine and sine are c and s, then a shift by x and y.
struct Transform { c: f64, s: f64, x: f64, y: f64 }

let IDENTITY = Transform { 1.0, 0.0, 0.0, 0.0 };

fn transform(r: u64) -> Transform {
    let a = (r % 64) as f64 - 31.5;
    let b = ((r >> 8) % 64) as f64 - 31.5;
    let length = sqrt(a * a + b * b);
    return Transform { a / length, b / length, ((r >> 16) % 64) as f64 - 32.0, ((r >> 24) % 64) as f64 - 32.0 };
}

// `local` carried out, and then `parent`.
fn compose(parent: Transform, local: Transform) -> Transform {
    return Transform {
        parent.c * local.c - parent.s * local.s,
        parent.s * local.c + parent.c * local.s,
        parent.c * local.x - parent.s * local.y + parent.x,
        parent.s * local.x + parent.c * local.y + parent.y,
    };
}

var state: u64 = 42;

// SplitMix64.
fn next() -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

struct Node { local: Transform, world: Transform, children: (Node&<u32>)[..4] }

// The tree's nodes live in one array, which outlives every reference into it.
recursive fn build(nodes: Node[>..]&, depth: i64) -> Node& {
    let r = next();
    let node: Node& = nodes.push(Node { local: transform(r), world: IDENTITY, children: [] });
    if depth == 0 { return node; }
    for i in 1 + ((r >> 32) % 4) as i64 {
        let child: Node& = build(nodes, depth - 1);
        node.children.push(child);
    }
    return node;
}

// Places the node and those under it, returning the sum of the whole parts of each one's x + y.
recursive fn place(node: Node&, parent: Transform) -> i64 {
    node.world = compose(parent, node.local);
    var sum = (node.world.x + node.world.y) as i64;
    for child in node.children { sum += place(child, node.world); }
    return sum;
}

fn main() {
    let depth, ok = parse_int(args()[1]);
    guard ok else { abort("usage: scene DEPTH"); }
    var nodes: Node[>..] = [];
    let root: Node& = build(nodes, depth);
    var total = 0;
    for frame in FRAMES {
        for move in MOVES {
            var node .= root;
            var steps = next() % (depth + 1) as u64;
            while steps > 0 && node.children.len > 0 {
                node .= node.children[(next() % node.children.len as u64) as i64];
                steps--;
            }
            node.local = transform(next());
        }
        total += place(root, IDENTITY);
    }
    print(nodes.len, " ", total);
}
