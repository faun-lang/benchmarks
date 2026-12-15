// Qsort: sort a linked list of random numbers a hundred times with quicksort.
// After Koka's test/fip/src/qsort/qsort-std.kk (Apache-2.0), taking its size as an
// argument, sorting the list a fixed hundred times, holding unsigned 32-bit
// numbers, and sorting a copy by relinking its nodes.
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

fn copy(nodes: Node[>..]&, list: Node?) -> Node? {
    var head: Node? = null;
    var last: Node? = null;
    var at = list;
    while at {
        let node .= nodes.push(Node { value: at.value, next: null });
        if last { last.next .= node; } else { head .= node; }
        last .= node;
        at .= at.next;
    }
    return head;
}

// Sorts the list and puts it in front of `sorted`, all of whose numbers are
// at least as large as its own.
recursive fn quicksort(xs: Node?, sorted: Node?) -> Node? {
    guard xs else { return sorted; }
    let pivot .= xs;
    var rest = pivot.next;
    var lo: Node? = null;
    var lo_last: Node? = null;
    var hi: Node? = null;
    var hi_last: Node? = null;
    while rest {
        let node .= rest;
        rest .= node.next;
        node.next .= null;
        if node.value < pivot.value {
            if lo_last { lo_last.next .= node; } else { lo .= node; }
            lo_last .= node;
        } else {
            if hi_last { hi_last.next .= node; } else { hi .= node; }
            hi_last .= node;
        }
    }
    pivot.next .= quicksort(hi, sorted);
    return quicksort(lo, pivot);
}

fn last(list: Node?, fallback: u32) -> u32 {
    var value = fallback;
    var at = list;
    while at { value = at.value; at .= at.next; }
    return value;
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: qsort SIZE"); }
    let n, ok = parse_int(given[1]);
    guard ok else { abort("usage: qsort SIZE"); }
    var list: Node[>..] = [];
    let xs = rand_list(list, n, 13);
    var total: u32 = 0;
    for i in 100 {
        // Each copy is its own array, gone at the end of the round.
        var sorted: Node[>..] = [];
        total += last(quicksort(copy(sorted, xs), null), 0);
    }
    print("total: ", total);
}
