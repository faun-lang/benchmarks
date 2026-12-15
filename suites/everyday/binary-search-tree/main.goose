// Binary search tree: insert numbers into a tree, and print its size and height.
import std;
import os;

// The nodes live in one grow-only array, each linked to its children by a
// 4-byte offset, null for none.
struct Node<T> { item: T, left: Node<T>&<u32>?, right: Node<T>&<u32>? }

fn insert<T>(nodes: Node<T>[>..]&, item: T) {
    if nodes.len == 0 { nodes.push(Node<T> { item: item, .. }); return; }
    var at .= nodes[0];
    loop {
        if item < at.item {
            let left = at.left;
            if left { at .= left; continue; }
            at.left .= nodes.push(Node<T> { item: item, .. });
            return;
        }
        if item > at.item {
            let right = at.right;
            if right { at .= right; continue; }
            at.right .= nodes.push(Node<T> { item: item, .. });
            return;
        }
        return;
    }
}

recursive fn size<T>(node: Node<T>?) -> i64 {
    guard node else { return 0; }
    return size(node.left) + 1 + size(node.right);
}

recursive fn height<T>(node: Node<T>?) -> i64 {
    guard node else { return 0; }
    return 1 + max(height(node.left), height(node.right));
}

fn main() {
    var line: u8[>..] = [];
    var nodes: Node<u64>[>..] = [];
    while read_line(line) {
        let n, ok = parse_uint(line);
        guard ok else { abort(str("not a number: ", line)); }
        insert(nodes, n);
        line.clear();
    }
    let root: Node<u64>? = if nodes.len > 0 { nodes[0] } else { null };
    print("size ", size(root));
    print("height ", height(root));
}
