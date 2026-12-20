// Bedcov: find how much of each query interval a sorted array of intervals, indexed as a tree, covers.
#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <print>
#include <string>
#include <vector>

struct Interval {
    std::int64_t start, end;
    // The largest end in the subtree under the interval.
    std::int64_t max = 0;
};

class SplitMix64 {
    std::uint64_t state;

public:
    explicit SplitMix64(std::uint64_t seed) : state(seed) {}

    std::uint64_t next() {
        std::uint64_t z = state += 0x9e3779b97f4a7c15;
        z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
        z = (z ^ z >> 27) * 0x94d049bb133111eb;
        return z ^ z >> 31;
    }

    std::vector<Interval> intervals(std::size_t n) {
        std::vector<Interval> a(n);
        for (auto& interval : a) {
            interval.start = next() >> 36;
            interval.end = interval.start + (next() >> 50);
        }
        return a;
    }
};

// Sorts the intervals and sets each one's `max`, the sorted array read as a
// complete binary tree whose leaves are the even positions. Returns the root's level.
int build(std::vector<Interval>& a) {
    std::ranges::sort(a, {}, &Interval::start);
    std::size_t n = a.size();
    // The last node present on the tree's right edge, and its `max`, stand in
    // for a right child past the end of the array.
    std::size_t last_i = 0;
    std::int64_t last = 0;
    for (std::size_t i = 0; i < n; i += 2) {
        last_i = i;
        last = a[i].max = a[i].end;
    }
    int k = 1;
    for (; std::size_t{1} << k <= n; k++) {
        std::size_t half = std::size_t{1} << (k - 1);
        for (std::size_t i = 2 * half - 1; i < n; i += 4 * half) {
            std::int64_t right = i + half < n ? a[i + half].max : last;
            a[i].max = std::max({a[i].end, a[i - half].max, right});
        }
        last_i = last_i >> k & 1 ? last_i - half : last_i + half;
        if (last_i < n && a[last_i].max > last) last = a[last_i].max;
    }
    return k - 1;
}

// Appends the intervals under node x, at level k, that overlap [start, end), in order.
void query(const std::vector<Interval>& a, std::size_t x, int k, std::int64_t start, std::int64_t end,
           std::vector<Interval>& hits) {
    std::size_t n = a.size();
    if (k <= 3) {
        // A small subtree: scan it.
        std::size_t first = x >> k << k, past = first + (std::size_t{2} << k) - 1;
        for (std::size_t i = first; i < past && i < n && a[i].start < end; i++) {
            if (start < a[i].end) hits.push_back(a[i]);
        }
        return;
    }
    std::size_t half = std::size_t{1} << (k - 1);
    if (x - half >= n || a[x - half].max > start) query(a, x - half, k - 1, start, end, hits);
    if (x < n && a[x].start < end) {
        if (start < a[x].end) hits.push_back(a[x]);
        query(a, x + half, k - 1, start, end, hits);
    }
}

int main(int argc, char** argv) {
    std::size_t n = argc > 1 ? std::stoull(argv[1]) : 1000000;
    SplitMix64 random(11);
    std::vector<Interval> index = random.intervals(n), queries = random.intervals(n);
    int levels = build(index);

    std::vector<Interval> hits;
    std::uint64_t overlaps = 0;
    std::int64_t covered = 0;
    for (const auto& q : queries) {
        hits.clear();
        query(index, (std::size_t{1} << levels) - 1, levels, q.start, q.end, hits);
        overlaps += hits.size();
        if (hits.empty()) continue;
        // The hits come sorted by start, so they merge into runs from left to right.
        std::int64_t from = std::max(hits[0].start, q.start), to = std::min(hits[0].end, q.end);
        for (const auto& h : hits) {
            std::int64_t s = std::max(h.start, q.start), e = std::min(h.end, q.end);
            if (s > to) {
                covered += to - from;
                from = s;
                to = e;
            } else {
                to = std::max(to, e);
            }
        }
        covered += to - from;
    }
    std::println("{} {}", overlaps, covered);
}
