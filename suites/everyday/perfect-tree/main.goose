// Perfect tree: build a perfect binary tree, and count its nodes.
import std;
import os;

// The nodes live in one grow-only array, each linked to its children by a
// 4-byte offset, null for a leaf.
struct Node { left: Node&<u32>?, right: Node&<u32>? }

recursive fn build(pool: Node[>..]&, depth: i64) -> Node&? {
    if depth == 0 { return null; }
    let left = build(pool, depth - 1);
    let right = build(pool, depth - 1);
    return pool.push(Node { left: left, right: right });
}

// Every node, the leaves among them.
recursive fn len(tree: Node&?) -> i64 {
    guard tree else { return 1; }
    return 1 + len(tree.left) + len(tree.right);
}

fn main() {
    let given = args();
    var depth = 10;
    if given.len > 1 { let d, ok = parse_int(given[1]); if ok { depth = d; } }
    var nodes: Node[>..] = [];
    let tree = build(nodes, depth);
    print("Depth ", depth, ": ", len(tree), " nodes");
}
