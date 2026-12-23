// Sorted map: insert, look up, visit in ranges and remove keys in a map that keeps them in order.
import std;
import os;
import slot_pool;

// Goose has no sorted map, so the program has one of its own, an AVL tree. A
// node names its children by their places in `nodes`, -1 for none.
struct Node { key: u64, value: u64, left: i64, right: i64, height: i64 }

var nodes = slot_pool<Node> {};

fn height(tree: i64) -> i64 {
    if tree < 0 { return 0; }
    return nodes.items[tree].height;
}

fn set_height(tree: i64) {
    let node .= nodes.items[tree];
    node.height = 1 + max(height(node.left), height(node.right));
}

fn rotate_left(tree: i64) -> i64 {
    let right = nodes.items[tree].right;
    nodes.items[tree].right = nodes.items[right].left;
    nodes.items[right].left = tree;
    set_height(tree);
    set_height(right);
    return right;
}

fn rotate_right(tree: i64) -> i64 {
    let left = nodes.items[tree].left;
    nodes.items[tree].left = nodes.items[left].right;
    nodes.items[left].right = tree;
    set_height(tree);
    set_height(left);
    return left;
}

// Restores the balance of a node whose sides differ in height by two at most.
fn balance(tree: i64) -> i64 {
    let left = nodes.items[tree].left;
    let right = nodes.items[tree].right;
    if height(left) > height(right) + 1 {
        if height(nodes.items[left].left) < height(nodes.items[left].right) {
            nodes.items[tree].left = rotate_left(left);
        }
        return rotate_right(tree);
    }
    if height(right) > height(left) + 1 {
        if height(nodes.items[right].right) < height(nodes.items[right].left) {
            nodes.items[tree].right = rotate_right(right);
        }
        return rotate_left(tree);
    }
    set_height(tree);
    return tree;
}

recursive fn insert(tree: i64, key: u64, value: u64) -> i64 {
    if tree < 0 { return nodes.alloc_index(Node { key: key, value: value, left: -1, right: -1, height: 1 }); }
    let node = nodes.items[tree];
    if key < node.key { nodes.items[tree].left = insert(node.left, key, value); }
    else if key > node.key { nodes.items[tree].right = insert(node.right, key, value); }
    else {
        nodes.items[tree].value = value;
        return tree;
    }
    return balance(tree);
}

// The place of the node with the key, or -1.
fn find(tree: i64, key: u64) -> i64 {
    var at = tree;
    while at >= 0 && nodes.items[at].key != key {
        at = if key < nodes.items[at].key { nodes.items[at].left } else { nodes.items[at].right };
    }
    return at;
}

// Takes the first node out of a tree that has one, and returns it and the rest.
recursive fn take_first(tree: i64) -> i64, i64 {
    let left = nodes.items[tree].left;
    if left < 0 { return tree, nodes.items[tree].right; }
    let first, rest = take_first(left);
    nodes.items[tree].left = rest;
    return first, balance(tree);
}

recursive fn remove(tree: i64, key: u64) -> i64 {
    if tree < 0 { return tree; }
    let node = nodes.items[tree];
    if key < node.key {
        nodes.items[tree].left = remove(node.left, key);
        return balance(tree);
    }
    if key > node.key {
        nodes.items[tree].right = remove(node.right, key);
        return balance(tree);
    }
    nodes.free(tree);
    if node.right < 0 { return node.left; }
    let first, rest = take_first(node.right);
    nodes.items[first].left = node.left;
    nodes.items[first].right = rest;
    return balance(first);
}

struct Total { count: i64, sum: u64 }

// Adds up the values of the keys from `low` up to but not including `high`.
recursive fn add_range(tree: i64, low: u64, high: u64, total: Total&) {
    if tree < 0 { return; }
    let node = nodes.items[tree];
    if node.key > low { add_range(node.left, low, high, total); }
    if node.key >= low && node.key < high {
        total.count++;
        total.sum += node.value;
    }
    if node.key < high { add_range(node.right, low, high, total); }
}

recursive fn walk(tree: i64, total: Total&) {
    if tree < 0 { return; }
    let node = nodes.items[tree];
    walk(node.left, total);
    total.count++;
    total.sum = total.sum * 31 + node.value;
    walk(node.right, total);
}

fn mix(i: u64) -> u64 {
    var z = i + 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn main() {
    let count, ok = parse_int(args()[1]);
    guard ok else { abort("usage: sorted-map N"); }
    let n = count as u64;
    var tree = -1;
    for i in n { tree = insert(tree, mix(i), i); }
    for j in n {
        tree = remove(tree, mix(mix(3 * n + j) % n));
        tree = insert(tree, mix(n + j), n + j);
    }

    var found = Total { count: 0, sum: 0 };
    for j in n {
        let at = find(tree, mix(mix(4 * n + j) % (3 * n)));
        if at >= 0 {
            found.count++;
            found.sum += nodes.items[at].value;
        }
    }
    print("found ", found.count, " ", found.sum);

    let largest = 0xffffffffffffffff;
    let width = largest / n * 10;
    var in_ranges = Total { count: 0, sum: 0 };
    for j in n / 4 {
        let low = mix(5 * n + j) % (largest - width);
        add_range(tree, low, low + width, in_ranges);
    }
    print("in ranges ", in_ranges.count, " ", in_ranges.sum);

    var walked = Total { count: 0, sum: 0 };
    for i in 10 { walk(tree, walked); }
    print("walked ", walked.count / 10, " ", walked.sum);
}
