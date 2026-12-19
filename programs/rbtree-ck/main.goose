// Rbtree-ck: insert n keys into a persistent red-black tree, keeping every fifth
// version, then count the values that are true in the last.
// After Koka's test/bench/koka/rbtree-ck.kk (Apache-2.0), taking its size as an
// argument. Versions share nodes, which live in one array and are never changed.
import std;
import os;

enum Color { Red, Black }

struct Node { color: Color, left: Node&<u32>?, key: i64, value: bool, right: Node&<u32>? }

fn node(nodes: Node[>..]&, color: Color, left: Node?, key: i64, value: bool, right: Node?) -> Node& {
    nodes.push(Node { color: color, left: left, key: key, value: value, right: right })
}

recursive fn count_true(t: Node?) -> i64 {
    guard t else { return 0; }
    return count_true(t.left) + (if t.value { 1 } else { 0 }) + count_true(t.right);
}

fn is_red(t: Node?) -> bool {
    guard t else { return false; }
    return t.color == Color.Red;
}

fn balance1(nodes: Node[>..]&, kv: i64, vv: bool, t: Node?, s: Node&) -> Node& {
    let l = s.left;
    if l && l.color == Color.Red {
        return node(nodes, Color.Red, node(nodes, Color.Black, l.left, l.key, l.value, l.right),
                    s.key, s.value, node(nodes, Color.Black, s.right, kv, vv, t));
    }
    let r = s.right;
    if r && r.color == Color.Red {
        return node(nodes, Color.Red, node(nodes, Color.Black, s.left, s.key, s.value, r.left),
                    r.key, r.value, node(nodes, Color.Black, r.right, kv, vv, t));
    }
    return node(nodes, Color.Black, node(nodes, Color.Red, s.left, s.key, s.value, s.right), kv, vv, t);
}

fn balance2(nodes: Node[>..]&, t: Node?, kv: i64, vv: bool, s: Node&) -> Node& {
    let l = s.left;
    if l && l.color == Color.Red {
        return node(nodes, Color.Red, node(nodes, Color.Black, t, kv, vv, l.left),
                    l.key, l.value, node(nodes, Color.Black, l.right, s.key, s.value, s.right));
    }
    let r = s.right;
    if r && r.color == Color.Red {
        return node(nodes, Color.Red, node(nodes, Color.Black, t, kv, vv, s.left),
                    s.key, s.value, node(nodes, Color.Black, r.left, r.key, r.value, r.right));
    }
    return node(nodes, Color.Black, t, kv, vv, node(nodes, Color.Red, s.left, s.key, s.value, s.right));
}

recursive fn ins(nodes: Node[>..]&, t: Node?, kx: i64, vx: bool) -> Node& {
    guard t else { return node(nodes, Color.Red, null, kx, vx, null); }
    let l = t.left;
    let r = t.right;
    let ky = t.key;
    let vy = t.value;
    if t.color == Color.Red {
        if kx < ky { return node(nodes, Color.Red, ins(nodes, l, kx, vx), ky, vy, r); }
        if kx == ky { return node(nodes, Color.Red, l, kx, vx, r); }
        return node(nodes, Color.Red, l, ky, vy, ins(nodes, r, kx, vx));
    }
    if kx < ky {
        if is_red(l) { return balance1(nodes, ky, vy, r, ins(nodes, l, kx, vx)); }
        return node(nodes, Color.Black, ins(nodes, l, kx, vx), ky, vy, r);
    }
    if kx == ky { return node(nodes, Color.Black, l, kx, vx, r); }
    if is_red(r) { return balance2(nodes, l, ky, vy, ins(nodes, r, kx, vx)); }
    return node(nodes, Color.Black, l, ky, vy, ins(nodes, r, kx, vx));
}

fn insert(nodes: Node[>..]&, t: Node?, k: i64, v: bool) -> Node& {
    let grown .= ins(nodes, t, k, v);
    if !is_red(t) { return grown; }
    return node(nodes, Color.Black, grown.left, grown.key, grown.value, grown.right);
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: rbtree-ck N"); }
    let n, ok = parse_int(given[1]);
    guard ok else { abort("usage: rbtree-ck N"); }
    var nodes: Node[>..] = [];
    var t: Node? = null;
    // The versions kept, every fifth one and the last.
    var kept: (Node?)[>..] = [];
    var k = n;
    while k >= 1 {
        t .= insert(nodes, t, k, k % 10 == 0);
        if k % 5 == 0 { kept.push(t); }
        k--;
    }
    kept.push(t);
    print(count_true(kept[kept.len - 1]));
}
