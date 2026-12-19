// Binary trees, after the benchmarks game's C program by Kevin Carson. Each
// tree is a pool of its own, freed at once when the function owning it
// returns.
import std;
import os;

struct Node { left: Node&<u32>?, right: Node&<u32>? }

recursive fn bottom_up(pool: Node[>..]&, depth: i64) -> Node& {
    if depth == 0 { return pool.push(Node {}); }
    let left: Node& = bottom_up(pool, depth - 1);
    let right: Node& = bottom_up(pool, depth - 1);
    return pool.push(Node { left: left, right: right });
}

recursive fn item_check(tree: Node&) -> i64 {
    let left = tree.left;
    guard left else { return 1; }
    let right = tree.right;
    guard right else { return 1; }
    return 1 + item_check(left) + item_check(right);
}

// Build a tree, check it and let it go.
fn checked(depth: i64) -> i64 {
    var pool: Node[>..] = [];
    return item_check(bottom_up(pool, depth));
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: binary-trees DEPTH"); }
    let n, ok = parse_int(given[1]);
    guard ok else { abort("usage: binary-trees DEPTH"); }
    let min_depth = 4;
    let max_depth = max(min_depth + 2, n);
    let stretch_depth = max_depth + 1;
    print("stretch tree of depth ", stretch_depth, "\t check: ", checked(stretch_depth));

    var long_lived_pool: Node[>..] = [];
    let long_lived: Node& = bottom_up(long_lived_pool, max_depth);

    var depth = min_depth;
    while depth <= max_depth {
        let iterations = 1 << (max_depth - depth + min_depth);
        var check = 0;
        for i in iterations { check += checked(depth); }
        print(iterations, "\t trees of depth ", depth, "\t check: ", check);
        depth += 2;
    }
    print("long lived tree of depth ", max_depth, "\t check: ", item_check(long_lived));
}
