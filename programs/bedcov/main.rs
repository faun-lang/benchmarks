// Bedcov: find how much of each query interval a sorted array of intervals, indexed as a tree, covers.

#[derive(Clone, Copy)]
struct Interval {
    start: i64,
    end: i64,
    /// The largest end in the subtree under the interval.
    max: i64,
}

struct SplitMix64(u64);

impl SplitMix64 {
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9e3779b97f4a7c15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
        z ^ (z >> 31)
    }

    fn intervals(&mut self, n: usize) -> Vec<Interval> {
        (0..n)
            .map(|_| {
                let start = (self.next() >> 36) as i64;
                let end = start + (self.next() >> 50) as i64;
                Interval { start, end, max: 0 }
            })
            .collect()
    }
}

/// Sorts the intervals and sets each one's `max`, the sorted array read as a
/// complete binary tree whose leaves are the even positions. Returns the root's level.
fn build(a: &mut [Interval]) -> u32 {
    a.sort_unstable_by_key(|interval| interval.start);
    let n = a.len();
    // The last node present on the tree's right edge, and its `max`, stand in
    // for a right child past the end of the array.
    let (mut last_i, mut last) = (0, 0);
    for i in (0..n).step_by(2) {
        a[i].max = a[i].end;
        (last_i, last) = (i, a[i].end);
    }
    let mut k = 1;
    while 1 << k <= n {
        let half = 1 << (k - 1);
        for i in (2 * half - 1..n).step_by(4 * half) {
            let right = if i + half < n { a[i + half].max } else { last };
            a[i].max = a[i].end.max(a[i - half].max).max(right);
        }
        last_i = if last_i >> k & 1 == 1 {
            last_i - half
        } else {
            last_i + half
        };
        if last_i < n && a[last_i].max > last {
            last = a[last_i].max;
        }
        k += 1;
    }
    k - 1
}

/// Appends the intervals under node x, at level k, that overlap [start, end), in order.
fn query(a: &[Interval], x: usize, k: u32, start: i64, end: i64, hits: &mut Vec<Interval>) {
    let n = a.len();
    if k <= 3 {
        // A small subtree: scan it.
        let first = x >> k << k;
        let past = (first + (2 << k) - 1).min(n);
        for interval in a[first.min(n)..past].iter().take_while(|i| i.start < end) {
            if start < interval.end {
                hits.push(*interval);
            }
        }
        return;
    }
    let half = 1 << (k - 1);
    if x - half >= n || a[x - half].max > start {
        query(a, x - half, k - 1, start, end, hits);
    }
    if x < n && a[x].start < end {
        if start < a[x].end {
            hits.push(a[x]);
        }
        query(a, x + half, k - 1, start, end, hits);
    }
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(1_000_000);
    let mut random = SplitMix64(11);
    let mut index = random.intervals(n);
    let queries = random.intervals(n);
    let levels = build(&mut index);

    let mut hits = Vec::new();
    let (mut overlaps, mut covered) = (0, 0);
    for q in &queries {
        hits.clear();
        query(&index, (1 << levels) - 1, levels, q.start, q.end, &mut hits);
        overlaps += hits.len();
        // The hits come sorted by start, so they merge into runs from left to right.
        let mut runs = hits
            .iter()
            .map(|h| (h.start.max(q.start), h.end.min(q.end)));
        let Some((mut from, mut to)) = runs.next() else {
            continue;
        };
        for (s, e) in runs {
            if s > to {
                covered += to - from;
                (from, to) = (s, e);
            } else {
                to = to.max(e);
            }
        }
        covered += to - from;
    }
    println!("{overlaps} {covered}");
}
