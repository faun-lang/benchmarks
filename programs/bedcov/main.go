// Bedcov: find how much of each query interval a sorted array of intervals, indexed as a tree, covers.
package main

import (
	"cmp"
	"fmt"
	"os"
	"slices"
	"strconv"
)

// max is the largest end in the subtree under the interval.
type interval struct{ start, end, max int64 }

type splitMix64 uint64

func (s *splitMix64) next() uint64 {
	*s += 0x9e3779b97f4a7c15
	z := uint64(*s)
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func (s *splitMix64) intervals(n int) []interval {
	a := make([]interval, n)
	for i := range a {
		a[i].start = int64(s.next() >> 36)
		a[i].end = a[i].start + int64(s.next()>>50)
	}
	return a
}

// build sorts the intervals and sets each one's max, the sorted array read as
// a complete binary tree whose leaves are the even positions. It returns the
// root's level.
func build(a []interval) int {
	slices.SortFunc(a, func(x, y interval) int { return cmp.Compare(x.start, y.start) })
	n := len(a)
	// The last node present on the tree's right edge, and its max, stand in
	// for a right child past the end of the array.
	lastI, last := 0, int64(0)
	for i := 0; i < n; i += 2 {
		a[i].max = a[i].end
		lastI, last = i, a[i].end
	}
	k := 1
	for ; 1<<k <= n; k++ {
		half := 1 << (k - 1)
		for i := 2*half - 1; i < n; i += 4 * half {
			right := last
			if i+half < n {
				right = a[i+half].max
			}
			a[i].max = max(a[i].end, a[i-half].max, right)
		}
		if lastI>>k&1 == 1 {
			lastI -= half
		} else {
			lastI += half
		}
		if lastI < n && a[lastI].max > last {
			last = a[lastI].max
		}
	}
	return k - 1
}

// query appends the intervals under node x, at level k, that overlap [start, end), in order.
func query(a []interval, x, k int, start, end int64, hits []interval) []interval {
	n := len(a)
	if k <= 3 {
		// A small subtree: scan it.
		first := x >> k << k
		for i := first; i < first+(2<<k)-1 && i < n && a[i].start < end; i++ {
			if start < a[i].end {
				hits = append(hits, a[i])
			}
		}
		return hits
	}
	half := 1 << (k - 1)
	if x-half >= n || a[x-half].max > start {
		hits = query(a, x-half, k-1, start, end, hits)
	}
	if x < n && a[x].start < end {
		if start < a[x].end {
			hits = append(hits, a[x])
		}
		hits = query(a, x+half, k-1, start, end, hits)
	}
	return hits
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	random := splitMix64(11)
	index := random.intervals(n)
	queries := random.intervals(n)
	levels := build(index)

	var hits []interval
	var overlaps, covered int64
	for _, q := range queries {
		hits = query(index, 1<<levels-1, levels, q.start, q.end, hits[:0])
		overlaps += int64(len(hits))
		if len(hits) == 0 {
			continue
		}
		// The hits come sorted by start, so they merge into runs from left to right.
		from, to := max(hits[0].start, q.start), min(hits[0].end, q.end)
		for _, h := range hits[1:] {
			s, e := max(h.start, q.start), min(h.end, q.end)
			if s > to {
				covered += to - from
				from, to = s, e
			} else {
				to = max(to, e)
			}
		}
		covered += to - from
	}
	fmt.Println(overlaps, covered)
}
