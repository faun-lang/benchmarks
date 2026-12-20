// Bedcov: find how much of each query interval a sorted array of intervals, indexed as a tree, covers.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// `max` is the largest end in the subtree under the interval.
typedef struct {
    int64_t start, end, max;
} Interval;

typedef struct {
    Interval *intervals;
    size_t count, capacity;
} Hits;

static uint64_t state = 11;

// SplitMix64.
static uint64_t next(void) {
    uint64_t z = state += 0x9e3779b97f4a7c15;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

static Interval *generate(size_t n) {
    Interval *a = malloc(n * sizeof(Interval));
    for (size_t i = 0; i < n; i++) {
        a[i].start = next() >> 36;
        a[i].end = a[i].start + (next() >> 50);
    }
    return a;
}

static int by_start(const void *a, const void *b) {
    int64_t x = ((const Interval *)a)->start, y = ((const Interval *)b)->start;
    return (x > y) - (x < y);
}

static int64_t max3(int64_t a, int64_t b, int64_t c) {
    int64_t m = a > b ? a : b;
    return m > c ? m : c;
}

// Sorts the intervals and sets each one's `max`, the sorted array read as a
// complete binary tree whose leaves are the even positions. Returns the root's level.
static int build(Interval *a, size_t n) {
    qsort(a, n, sizeof(Interval), by_start);
    // The last node present on the tree's right edge, and its `max`, stand in
    // for a right child past the end of the array.
    size_t last_i = 0;
    int64_t last = 0;
    for (size_t i = 0; i < n; i += 2) {
        last_i = i;
        last = a[i].max = a[i].end;
    }
    int k = 1;
    for (; (size_t)1 << k <= n; k++) {
        size_t half = (size_t)1 << (k - 1);
        for (size_t i = 2 * half - 1; i < n; i += 4 * half) {
            int64_t right = i + half < n ? a[i + half].max : last;
            a[i].max = max3(a[i].end, a[i - half].max, right);
        }
        last_i = last_i >> k & 1 ? last_i - half : last_i + half;
        if (last_i < n && a[last_i].max > last) last = a[last_i].max;
    }
    return k - 1;
}

static void hit(Hits *hits, Interval interval) {
    if (hits->count == hits->capacity) {
        hits->capacity = hits->capacity ? 2 * hits->capacity : 16;
        hits->intervals = realloc(hits->intervals, hits->capacity * sizeof(Interval));
    }
    hits->intervals[hits->count++] = interval;
}

// Appends the intervals under node x, at level k, that overlap [start, end), in order.
static void query(const Interval *a, size_t n, size_t x, int k, int64_t start, int64_t end, Hits *hits) {
    if (k <= 3) {
        // A small subtree: scan it.
        size_t first = x >> k << k, past = first + ((size_t)2 << k) - 1;
        for (size_t i = first; i < past && i < n && a[i].start < end; i++) {
            if (start < a[i].end) hit(hits, a[i]);
        }
        return;
    }
    size_t half = (size_t)1 << (k - 1);
    if (x - half >= n || a[x - half].max > start) query(a, n, x - half, k - 1, start, end, hits);
    if (x < n && a[x].start < end) {
        if (start < a[x].end) hit(hits, a[x]);
        query(a, n, x + half, k - 1, start, end, hits);
    }
}

int main(int argc, char **argv) {
    size_t n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000000;
    Interval *index = generate(n), *queries = generate(n);
    int levels = build(index, n);
    Hits hits = {NULL, 0, 0};
    uint64_t overlaps = 0;
    int64_t covered = 0;
    for (size_t j = 0; j < n; j++) {
        int64_t start = queries[j].start, end = queries[j].end;
        hits.count = 0;
        query(index, n, ((size_t)1 << levels) - 1, levels, start, end, &hits);
        overlaps += hits.count;
        if (hits.count == 0) continue;
        // The hits come sorted by start, so they merge into runs from left to right.
        int64_t from = 0, to = 0;
        for (size_t i = 0; i < hits.count; i++) {
            int64_t s = hits.intervals[i].start > start ? hits.intervals[i].start : start;
            int64_t e = hits.intervals[i].end < end ? hits.intervals[i].end : end;
            if (i == 0 || s > to) {
                covered += to - from;
                from = s;
                to = e;
            } else if (e > to) {
                to = e;
            }
        }
        covered += to - from;
    }
    printf("%llu %lld\n", (unsigned long long)overlaps, (long long)covered);
    free(hits.intervals);
    free(queries);
    free(index);
}
