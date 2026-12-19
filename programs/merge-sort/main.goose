// Msort: sort a hundred linked lists of random numbers with Haskell's merge sort,
// each from a seed of its own.
// After Koka's test/fip/src/msort/msort-std.kk (Apache-2.0), taking its size as an
// argument, sorting a fixed hundred lists, round i's made from seed i, holding
// unsigned 32-bit numbers, and keeping the runs in an array.
import std;
import os;

// A list's nodes live in one array, each linked to the next by a 4-byte offset.
struct Node { value: u32, next: Node&<u32>? }

fn rand_list(nodes: Node[>..]&, n: i64, seed: u32) -> Node? {
    var head: Node? = null;
    var last: Node? = null;
    var s = seed;
    for i in n {
        s = s * 22695477 + 1;
        let node .= nodes.push(Node { value: s, next: null });
        if last { last.next .= node; } else { head .= node; }
        last .= node;
    }
    return head;
}

fn reverse(list: Node?) -> Node? {
    var done: Node? = null;
    var rest = list;
    while rest {
        let node .= rest;
        rest .= node.next;
        node.next .= done;
        done .= node;
    }
    return done;
}

// Copies the list into runs: each strictly descending run is reversed as it
// is copied, and each ascending one is copied backwards and then reversed.
fn sequences(nodes: Node[>..]&, runs: (Node?)[>..]&, xs: Node?) {
    var rest = xs;
    while rest {
        let a .= rest;
        var chain .= nodes.push(Node { value: a.value, next: null });
        var b = a.next;
        let descending = if b { a.value > b.value } else { false };
        while b {
            if descending != (chain.value > b.value) { break; }
            chain .= nodes.push(Node { value: b.value, next: chain });
            b .= b.next;
        }
        runs.push(if descending { chain } else { reverse(chain) });
        rest .= b;
    }
}

fn merge(xs: Node?, ys: Node?) -> Node? {
    var head: Node? = null;
    var last: Node? = null;
    var x = xs;
    var y = ys;
    while x && y {
        var node: Node? = null;
        if x.value > y.value { node .= y; y .= y.next; } else { node .= x; x .= x.next; }
        if last { last.next .= node; } else { head .= node; }
        last .= node;
    }
    let rest: Node? = if x { x } else { y };
    if last { last.next .= rest; } else { head .= rest; }
    return head;
}

// Merges the runs in pairs until one is left, each pass in place.
fn merge_all(runs: (Node?)[>..]&) -> Node? {
    if runs.len == 0 { return null; }
    while runs.len > 1 {
        var merged = 0;
        var i = 0;
        while i < runs.len {
            runs[merged] .= if i + 1 < runs.len { merge(runs[i], runs[i + 1]) } else { runs[i] };
            merged++;
            i += 2;
        }
        runs.resize(merged);
    }
    return runs[0];
}

fn last(list: Node?, fallback: u32) -> u32 {
    var value = fallback;
    var at = list;
    while at { value = at.value; at .= at.next; }
    return value;
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: msort SIZE"); }
    let n, ok = parse_int(given[1]);
    guard ok else { abort("usage: msort SIZE"); }
    var total: u32 = 0;
    for i in 100 {
        // Each round's list, nodes and runs are arrays of its own, gone at its end.
        var list: Node[>..] = [];
        let xs = rand_list(list, n, (i + 1) as! u32);
        var nodes: Node[>..] = [];
        var runs: (Node?)[>..] = [];
        sequences(nodes, runs, xs);
        total += last(merge_all(runs), 0);
    }
    print("total: ", total);
}
