// Rbtree: insert keys into a left-leaning red-black tree, then count the true values.
import std;
import os;

// A node names its children by their places in `nodes`, -1 for none.
struct Node { key: i64, value: bool, red: bool, left: i32, right: i32 }

var nodes: Node[>..] = [];

fn is_red(node: i32) -> bool { node >= 0 && nodes[node].red }

fn rotate_left(node: i32) -> i32 {
    let right = nodes[node].right;
    nodes[node].right = nodes[right].left;
    nodes[right].left = node;
    nodes[right].red = nodes[node].red;
    nodes[node].red = true;
    return right;
}

fn rotate_right(node: i32) -> i32 {
    let left = nodes[node].left;
    nodes[node].left = nodes[left].right;
    nodes[left].right = node;
    nodes[left].red = nodes[node].red;
    nodes[node].red = true;
    return left;
}

recursive fn insert(tree: i32, key: i64, value: bool) -> i32 {
    if tree < 0 {
        nodes.push(Node { key: key, value: value, red: true, left: -1, right: -1 });
        return (nodes.len - 1) as i32;
    }
    var node = tree;
    if key < nodes[node].key { nodes[node].left = insert(nodes[node].left, key, value); }
    else if key > nodes[node].key { nodes[node].right = insert(nodes[node].right, key, value); }
    else { nodes[node].value = value; }

    if is_red(nodes[node].right) && !is_red(nodes[node].left) { node = rotate_left(node); }
    if is_red(nodes[node].left) && is_red(nodes[nodes[node].left].left) { node = rotate_right(node); }
    if is_red(nodes[node].left) && is_red(nodes[node].right) {
        nodes[node].red = true;
        nodes[nodes[node].left].red = false;
        nodes[nodes[node].right].red = false;
    }
    return node;
}

recursive fn count(tree: i32) -> i64 {
    if tree < 0 { return 0; }
    let node = nodes[tree];
    return (if node.value { 1 } else { 0 }) + count(node.left) + count(node.right);
}

recursive fn height(tree: i32) -> i64 {
    if tree < 0 { return 0; }
    return 1 + max(height(nodes[tree].left), height(nodes[tree].right));
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: rbtree N"); }
    var tree: i32 = -1;
    var key = n - 1;
    while key >= 0 {
        tree = insert(tree, key, key % 10 == 0);
        nodes[tree].red = false;
        key--;
    }
    print(count(tree), " ", height(tree));
}
