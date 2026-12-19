// Invert tree: build a perfect binary tree, invert a copy of it twice, and
// check that it is the original again.
import std;
import os;

// The nodes live in one grow-only array, each linked to its children by a
// 4-byte offset, null for a leaf.
struct Node { n: u64, left: Node&<u32>?, right: Node&<u32>? }

// Its nodes numbered from n as a heap numbers them, so no two subtrees are equal.
recursive fn build(pool: Node[>..]&, depth: i64, n: u64) -> Node&? {
    if depth == 0 { return null; }
    let left = build(pool, depth - 1, 2 * n);
    let right = build(pool, depth - 1, 2 * n + 1);
    return pool.push(Node { n: n, left: left, right: right });
}

recursive fn copy(pool: Node[>..]&, tree: Node&?) -> Node&? {
    guard tree else { return null; }
    let left = copy(pool, tree.left);
    let right = copy(pool, tree.right);
    return pool.push(Node { n: tree.n, left: left, right: right });
}

recursive fn invert(tree: Node&?) {
    guard tree else { return; }
    let left = tree.left;
    tree.left .= tree.right;
    tree.right .= left;
    invert(tree.left);
    invert(tree.right);
}

recursive fn equal(a: Node&?, b: Node&?) -> bool {
    guard a else { return !b; }
    guard b else { return false; }
    return a.n == b.n && equal(a.left, b.left) && equal(a.right, b.right);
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
    let tree = build(nodes, depth, 1);
    var copies: Node[>..] = [];
    let back = copy(copies, tree);
    invert(back);
    invert(back);
    print("Depth ", depth, ": ", len(tree), " nodes, inverted twice is the same: ", if equal(tree, back) { "True" } else { "False" });
}
