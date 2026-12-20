// Bedcov: find how much of each query interval a sorted array of intervals, indexed as a tree, covers.
import std;
import os;

// `max` is the largest end in the subtree under the interval.
struct Interval { start: i64, end: i64, max: i64 }

var state: u64 = 11;

// SplitMix64.
fn next() -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn generate(intervals: Interval[>..]&, n: i64) {
    for i in n {
        let start = (next() >> 36) as i64;
        intervals.push(Interval { start, start + (next() >> 50) as i64, 0 });
    }
}

// Sorts the intervals and sets each one's `max`, the sorted array read as a
// complete binary tree whose leaves are the even positions. Returns the root's level.
fn build(a: Interval[:]) -> i64 {
    sort(a) { x, y => x.start < y.start };
    let n = a.len;
    // The last node present on the tree's right edge, and its `max`, stand in
    // for a right child past the end of the array.
    var last_i = 0;
    var last = 0;
    for j in (n + 1) / 2 {
        let i = 2 * j;
        a[i].max = a[i].end;
        last_i = i;
        last = a[i].end;
    }
    var k = 1;
    while 1 << k <= n {
        let half = 1 << (k - 1);
        var i = 2 * half - 1;
        while i < n {
            let right = if i + half < n { a[i + half].max } else { last };
            a[i].max = max(max(a[i].end, a[i - half].max), right);
            i += 4 * half;
        }
        last_i = if last_i >> k & 1 == 1 { last_i - half } else { last_i + half };
        if last_i < n && a[last_i].max > last { last = a[last_i].max; }
        k++;
    }
    return k - 1;
}

// Appends the intervals under node x, at level k, that overlap [start, end), in order.
recursive fn query(a: Interval[:], x: i64, k: i64, start: i64, end: i64, hits: Interval[>..]&) {
    let n = a.len;
    if k <= 3 {
        // A small subtree: scan it.
        let first = x >> k << k;
        var i = first;
        while i < min(first + (2 << k) - 1, n) && a[i].start < end {
            if start < a[i].end { hits.push(a[i]); }
            i++;
        }
        return;
    }
    let half = 1 << (k - 1);
    if x - half >= n || a[x - half].max > start { query(a, x - half, k - 1, start, end, hits); }
    if x < n && a[x].start < end {
        if start < a[x].end { hits.push(a[x]); }
        query(a, x + half, k - 1, start, end, hits);
    }
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: bedcov N"); }
    var index: Interval[>..] = [];
    generate(index, n);
    var queries: Interval[>..] = [];
    generate(queries, n);
    let levels = build(index);

    var hits: Interval[>..] = [];
    var overlaps = 0;
    var covered = 0;
    for q in queries {
        hits.clear();
        query(index, (1 << levels) - 1, levels, q.start, q.end, hits);
        overlaps += hits.len;
        if hits.len == 0 { continue; }
        // The hits come sorted by start, so they merge into runs from left to right.
        var from = max(hits[0].start, q.start);
        var to = min(hits[0].end, q.end);
        for h in hits[1..] {
            let s = max(h.start, q.start);
            let e = min(h.end, q.end);
            if s > to {
                covered += to - from;
                from = s;
                to = e;
            } else {
                to = max(to, e);
            }
        }
        covered += to - from;
    }
    print(overlaps, " ", covered);
}
