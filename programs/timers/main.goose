// Timers: fire the earliest of many timers and set it again, over and over, putting off others as it goes.
import std;
import os;
import slot_pool;

let TASKS: u64 = 50000;

struct Timer { time: u64, task: u64 }

// Whether the timer is before the other, by time and then by task.
fn before(a: Timer, b: Timer) -> bool { a.time < b.time || (a.time == b.time && a.task < b.task) }

// Goose has no sorted map, so the program has one of its own, an AVL tree. A
// node names its children by their places in `nodes`, -1 for none.
struct Node { timer: Timer, left: i64, right: i64, height: i64 }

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

recursive fn insert(tree: i64, timer: Timer) -> i64 {
    if tree < 0 { return nodes.alloc_index(Node { timer: timer, left: -1, right: -1, height: 1 }); }
    let node = nodes.items[tree];
    if before(timer, node.timer) { nodes.items[tree].left = insert(node.left, timer); }
    else if before(node.timer, timer) { nodes.items[tree].right = insert(node.right, timer); }
    else { return tree; }
    return balance(tree);
}

// Takes the first node out of a tree that has one, and returns it and the rest.
recursive fn take_first(tree: i64) -> i64, i64 {
    let left = nodes.items[tree].left;
    if left < 0 { return tree, nodes.items[tree].right; }
    let first, rest = take_first(left);
    nodes.items[tree].left = rest;
    return first, balance(tree);
}

recursive fn remove(tree: i64, timer: Timer) -> i64 {
    if tree < 0 { return tree; }
    let node = nodes.items[tree];
    if before(timer, node.timer) {
        nodes.items[tree].left = remove(node.left, timer);
        return balance(tree);
    }
    if before(node.timer, timer) {
        nodes.items[tree].right = remove(node.right, timer);
        return balance(tree);
    }
    nodes.free(tree);
    if node.right < 0 { return node.left; }
    let first, rest = take_first(node.right);
    nodes.items[first].left = node.left;
    nodes.items[first].right = rest;
    return balance(first);
}

fn mix(i: u64) -> u64 {
    var z = i + 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn main() {
    let count, ok = parse_int(args()[1]);
    guard ok else { abort("usage: timers N"); }
    var due: u64[>..] = [];
    var timers = -1;
    for task in TASKS {
        due.push(mix(task) % 1000000);
        timers = insert(timers, Timer { time: due[task], task: task });
    }

    var now: u64 = 0;
    var checksum: u64 = 0;
    for j in count as u64 {
        let first, rest = take_first(timers);
        let fired = nodes.items[first].timer;
        nodes.free(first);
        now = fired.time;
        checksum = checksum * 31 + fired.task;
        due[fired.task] = now + mix(TASKS + 2 * j) % 1000000 + 1;
        timers = insert(rest, Timer { time: due[fired.task], task: fired.task });

        let s = mix(TASKS + 1 + 2 * j);
        let task = (s >> 32) % TASKS;
        timers = remove(timers, Timer { time: due[task], task: task });
        due[task] = now + s % 1000000 + 1;
        timers = insert(timers, Timer { time: due[task], task: task });
    }
    print(now, " ", checksum);
}
