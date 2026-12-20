// Havlak: find the loops of random control-flow graphs by Havlak's algorithm.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const outerLoops = 50

type link struct{ from, to int }

// baseLoop is a loop of ten blocks, three loops deep, as links between offsets from its first.
var baseLoop = []link{
	{0, 1}, {1, 2}, {1, 3}, {2, 4}, {3, 4}, {4, 5}, {5, 6}, {5, 7},
	{6, 8}, {7, 8}, {8, 9}, {8, 5}, {4, 1}, {9, 0}, {9, 10},
}

var state uint64

func nextRandom() uint64 {
	state += 0x9e3779b97f4a7c15
	z := state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

// nest adds a loop from block at holding base loops and loops like itself,
// nested at most five deep, and returns the block after it.
func nest(links []link, at, depth int) ([]link, int) {
	top := at
	at++
	links = append(links, link{top, at})
	for children := 1 + nextRandom()%6; children > 0; children-- {
		if nextRandom()%4 == 0 && depth < 5 {
			links, at = nest(links, at, depth+1)
		} else {
			for _, l := range baseLoop {
				links = append(links, link{at + l.from, at + l.to})
			}
			at += 10
		}
	}
	links = append(links, link{at, at + 1}, link{at, top})
	return links, at + 1
}

// search is a depth-first numbering: each block's number, the blocks in the
// order numbered, and the last number beneath each.
type search struct {
	number, order, last []int
}

func (s *search) visit(successors [][]int, at int) {
	here := len(s.order)
	s.number[at] = here
	s.order = append(s.order, at)
	for _, next := range successors[at] {
		if s.number[next] < 0 {
			s.visit(successors, next)
		}
	}
	s.last[here] = len(s.order) - 1
}

func find(parent []int, x int) int {
	if parent[x] != x {
		parent[x] = find(parent, parent[x])
	}
	return parent[x]
}

// findLoops returns the number of loops in the graph and the sum of their depths.
func findLoops(successors, predecessors [][]int) (loops, depths int) {
	count := len(successors)
	s := search{make([]int, count), make([]int, 0, count), make([]int, count)}
	for i := range s.number {
		s.number[i] = -1
	}
	s.visit(successors, 0)

	// Each block's predecessors by number: back from beneath it, or other.
	back := make([][]int, count)
	other := make([][]int, count)
	for w := range count {
		for _, predecessor := range predecessors[s.order[w]] {
			v := s.number[predecessor]
			if w <= v && v <= s.last[w] {
				back[w] = append(back[w], v)
			} else {
				other[w] = append(other[w], v)
			}
		}
	}

	parent := make([]int, count)
	header := make([]int, count)
	for w := range count {
		parent[w] = w
		header[w] = w
	}
	pooled := make([]bool, count)
	isHeader := make([]bool, count)
	for w := count - 1; w >= 0; w-- {
		var pool []int
		for _, v := range back[w] {
			if v == w {
				isHeader[w] = true
				continue
			}
			x := find(parent, v)
			if !pooled[x] {
				pooled[x] = true
				pool = append(pool, x)
			}
		}
		for i := 0; i < len(pool); i++ {
			for _, y := range other[pool[i]] {
				y = find(parent, y)
				// A block outside the header's subtree would make the loop irreducible.
				if y != w && w <= y && y <= s.last[w] && !pooled[y] {
					pooled[y] = true
					pool = append(pool, y)
				}
			}
		}
		if len(pool) > 0 {
			isHeader[w] = true
		}
		for _, x := range pool {
			parent[x] = w
			header[x] = w
		}
	}

	// A header's own header was numbered before it, so its depth is known.
	depth := make([]int, count)
	for w := range count {
		depth[w] = 1
		if header[w] != w {
			depth[w] = depth[header[w]] + 1
		}
		if isHeader[w] {
			loops++
			depths += depth[w]
		}
	}
	return loops, depths
}

func main() {
	rounds, _ := strconv.Atoi(os.Args[1])
	loops, depths := 0, 0
	for range rounds {
		links := []link{{0, 2}}
		at := 2
		for range outerLoops {
			links, at = nest(links, at, 1)
		}
		links = append(links, link{at, 1})

		successors := make([][]int, at+1)
		predecessors := make([][]int, at+1)
		for _, l := range links {
			successors[l.from] = append(successors[l.from], l.to)
			predecessors[l.to] = append(predecessors[l.to], l.from)
		}
		roundLoops, roundDepths := findLoops(successors, predecessors)
		loops += roundLoops
		depths += roundDepths
	}
	fmt.Println(loops, depths)
}
