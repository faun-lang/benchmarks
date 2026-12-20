// Binary trees: build perfect binary trees and count their nodes, each tree's nodes in an array of its own.
import std;
import os;

struct Node { left: Node&<u32>?, right: Node&<u32>? }

recursive fn tree(nodes: Node[>..]&, depth: i64) -> Node& {
    if depth == 0 { return nodes.push(Node {}); }
    let left: Node& = tree(nodes, depth - 1);
    let right: Node& = tree(nodes, depth - 1);
    return nodes.push(Node { left: left, right: right });
}

recursive fn count(node: Node&) -> i64 {
    let left = node.left;
    guard left else { return 1; }
    let right = node.right;
    guard right else { return 1; }
    return 1 + count(left) + count(right);
}

// A tree built, counted and freed when this returns.
fn count_new(depth: i64) -> i64 {
    var nodes: Node[>..] = [];
    return count(tree(nodes, depth));
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: binary-trees DEPTH"); }
    let min_depth = 4;
    let max_depth = max(n, min_depth + 2);

    print("stretch tree of depth ", max_depth + 1, "\t check: ", count_new(max_depth + 1));

    var long_lived_nodes: Node[>..] = [];
    let long_lived: Node& = tree(long_lived_nodes, max_depth);
    var depth = min_depth;
    while depth <= max_depth {
        let trees = 1 << (max_depth - depth + min_depth);
        var nodes = 0;
        for i in trees { nodes += count_new(depth); }
        print(trees, "\t trees of depth ", depth, "\t check: ", nodes);
        depth += 2;
    }
    print("long lived tree of depth ", max_depth, "\t check: ", count(long_lived));
}
