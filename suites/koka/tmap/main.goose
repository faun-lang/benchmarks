// Tmap: copy a balanced tree of the numbers 1 to n a thousand times, round i
// adding i to each number, and sum each copy.
// After Koka's test/fip/src/tmap/tmap-std.c (Apache-2.0), copying the tree a fixed
// thousand times, round i adding i where it adds 1, and summing in unsigned 32-bit numbers, which wrap.
import std;
import os;

// The nodes of a tree live in one array, linked by 4-byte offsets.
struct Node { data: u32, left: Node&<u32>?, right: Node&<u32>? }

recursive fn insert_range(nodes: Node[>..]&, start: i64, end: i64) -> Node? {
    if start > end { return null; }
    let mid = start + (end - start) / 2;
    let node .= nodes.push(Node { data: mid as! u32, .. });
    node.left .= insert_range(nodes, start, mid - 1);
    node.right .= insert_range(nodes, mid + 1, end);
    return node;
}

recursive fn sum_tree(node: Node?) -> u32 {
    guard node else { return 0; }
    return node.data + sum_tree(node.left) + sum_tree(node.right);
}

recursive fn tmap(nodes: Node[>..]&, from: Node?, k: u32) -> Node? {
    guard from else { return null; }
    let node .= nodes.push(Node { data: from.data + k, .. });
    node.left .= tmap(nodes, from.left, k);
    node.right .= tmap(nodes, from.right, k);
    return node;
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: tmap SIZE"); }
    let n, ok = parse_int(given[1]);
    guard ok else { abort("usage: tmap SIZE"); }
    var tree: Node[>..] = [];
    let xs = insert_range(tree, 1, n);
    var x: u32 = 0;
    for i in 1000 {
        // Each copy is its own array, gone at the end of the round.
        var copy: Node[>..] = [];
        x += sum_tree(tmap(copy, xs, (i + 1) as! u32));
    }
    print("total: ", x);
}
