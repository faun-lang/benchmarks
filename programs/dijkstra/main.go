// Dijkstra: find the shortest paths from one node through a random graph with a binary heap.
package main

import (
	"container/heap"
	"fmt"
	"math"
	"os"
	"strconv"
)

const degree = 6

type edge struct {
	to, weight uint32
}

type entry struct {
	distance uint64
	node     uint32
}

// A min-heap of entries by distance, for container/heap.
type entries []entry

func (h entries) Len() int           { return len(h) }
func (h entries) Less(i, j int) bool { return h[i].distance < h[j].distance }
func (h entries) Swap(i, j int)      { h[i], h[j] = h[j], h[i] }
func (h *entries) Push(x any)        { *h = append(*h, x.(entry)) }
func (h *entries) Pop() any {
	last := (*h)[len(*h)-1]
	*h = (*h)[:len(*h)-1]
	return last
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	var seed uint64
	random := func() uint32 {
		seed = seed*6364136223846793005 + 1442695040888963407
		return uint32(seed >> 32)
	}
	edges := make([]edge, 0, n*degree)
	for u := range n {
		for k := range degree {
			to := uint32((u + 1) % n)
			if k > 0 {
				to = random() % uint32(n)
			}
			edges = append(edges, edge{to, random()%1000 + 1})
		}
	}

	distances := make([]uint64, n)
	for u := range distances {
		distances[u] = math.MaxUint64
	}
	distances[0] = 0
	h := &entries{{0, 0}}
	for h.Len() > 0 {
		nearest := heap.Pop(h).(entry)
		// A node is pushed again each time a shorter path to it is found.
		if nearest.distance > distances[nearest.node] {
			continue
		}
		for _, e := range edges[nearest.node*degree : (nearest.node+1)*degree] {
			distance := nearest.distance + uint64(e.weight)
			if distance < distances[e.to] {
				distances[e.to] = distance
				heap.Push(h, entry{distance, e.to})
			}
		}
	}

	var sum, largest uint64
	for _, distance := range distances {
		sum += distance
		largest = max(largest, distance)
	}
	fmt.Println(sum, largest)
}
