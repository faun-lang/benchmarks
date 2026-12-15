// Rbtree: insert n keys into a red-black tree, then count the values that are true.
// After Koka's test/fip/src/rbtree/rbtree-clrs.c (Apache-2.0), the tree of
// 'Introduction to Algorithms' changed in place, adapted to the driver of Koka's
// test/bench/koka/rbtree.kk: one tree of n keys, its size as an argument.
import std;
import os;

enum Color { Red, Black }

// The nodes live in one array, linked by 4-byte offsets; the first is the
// sentinel that stands for every leaf, so no link is ever null.
struct Node {
    key: i32,
    value: bool,
    color: Color,
    left: Node&<u32>,
    right: Node&<u32>,
    parent: Node&<u32>,
}

struct Tree { nodes: Node[>..]&, nil: Node&, root: Node& }

fn left_rotate(t: Tree&, x: Node&) {
    let y .= x.right;
    x.right .= y.left;
    if !(y.left .== t.nil) { y.left.parent .= x; }
    y.parent .= x.parent;
    if x.parent .== t.nil { t.root .= y; }
    else if x .== x.parent.left { x.parent.left .= y; }
    else { x.parent.right .= y; }
    y.left .= x;
    x.parent .= y;
}

fn right_rotate(t: Tree&, x: Node&) {
    let y .= x.left;
    x.left .= y.right;
    if !(y.right .== t.nil) { y.right.parent .= x; }
    y.parent .= x.parent;
    if x.parent .== t.nil { t.root .= y; }
    else if x .== x.parent.right { x.parent.right .= y; }
    else { x.parent.left .= y; }
    y.right .= x;
    x.parent .= y;
}

fn insert_fixup(t: Tree&, node: Node&) {
    var z .= node;
    while z.parent.color == Color.Red {
        if z.parent .== z.parent.parent.left {
            let y .= z.parent.parent.right;
            if y.color == Color.Red {
                z.parent.color = Color.Black;
                y.color = Color.Black;
                z.parent.parent.color = Color.Red;
                z .= z.parent.parent;
            } else {
                if z .== z.parent.right {
                    z .= z.parent;
                    left_rotate(t, z);
                }
                z.parent.color = Color.Black;
                z.parent.parent.color = Color.Red;
                right_rotate(t, z.parent.parent);
            }
        } else {
            let y .= z.parent.parent.left;
            if y.color == Color.Red {
                z.parent.color = Color.Black;
                y.color = Color.Black;
                z.parent.parent.color = Color.Red;
                z .= z.parent.parent;
            } else {
                if z .== z.parent.left {
                    z .= z.parent;
                    right_rotate(t, z);
                }
                z.parent.color = Color.Black;
                z.parent.parent.color = Color.Red;
                left_rotate(t, z.parent.parent);
            }
        }
    }
    t.root.color = Color.Black;
}

fn insert(t: Tree&, key: i32, value: bool) {
    var y .= t.nil;
    var x .= t.root;
    while !(x .== t.nil) {
        y .= x;
        if key < x.key { x .= x.left; } else { x .= x.right; }
    }
    let z .= t.nodes.push(Node {
        key: key, value: value, color: Color.Red, left: t.nil, right: t.nil, parent: y,
    });
    if y .== t.nil { t.root .= z; }
    else if key < y.key { y.left .= z; }
    else { y.right .= z; }
    insert_fixup(t, z);
}

recursive fn count_true(t: Tree&, n: Node&) -> i64 {
    if n .== t.nil { return 0; }
    return count_true(t, n.left) + count_true(t, n.right) + (if n.value { 1 } else { 0 });
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: rbtree N"); }
    let n, ok = parse_int(given[1]);
    guard ok else { abort("usage: rbtree N"); }
    var nodes: Node[>..] = [];
    let sentinel .= nodes.push(Node {
        key: 0, value: false, color: Color.Black, left: self, right: self, parent: self,
    });
    var t = Tree { nodes: nodes, nil: sentinel, root: sentinel };
    var i = n - 1;
    while i >= 0 {
        insert(t, i as i32, i % 10 == 0);
        i--;
    }
    print(count_true(t, t.root));
}
