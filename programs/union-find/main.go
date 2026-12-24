// Union-find: Kruskal's minimum spanning forest of a random graph, joined by union-find.
package main

import (
	"cmp"
	"fmt"
	"os"
	"slices"
	"strconv"
)

type edge struct {
	weight   uint64
	from, to uint32
}

func nextRandom(state *uint64) uint64 {
	*state += 0x9e3779b97f4a7c15
	z := *state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

// find uses path halving: each node passed points to its grandparent.
func find(parent []uint32, x uint32) uint32 {
	for parent[x] != x {
		parent[x] = parent[parent[x]]
		x = parent[x]
	}
	return x
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	var state uint64
	edges := make([]edge, 4*n)
	for i := range edges {
		edges[i].from = uint32(nextRandom(&state) % uint64(n))
		edges[i].to = uint32(nextRandom(&state) % uint64(n))
		edges[i].weight = nextRandom(&state) % 1000000
	}
	slices.SortFunc(edges, func(a, b edge) int { return cmp.Compare(a.weight, b.weight) })

	parent := make([]uint32, n)
	size := make([]uint32, n)
	for v := range n {
		parent[v] = uint32(v)
		size[v] = 1
	}
	var total uint64
	joined := 0
	for _, e := range edges {
		a, b := find(parent, e.from), find(parent, e.to)
		if a == b {
			continue
		}
		if size[a] < size[b] {
			a, b = b, a
		}
		parent[b] = a
		size[a] += size[b]
		total += e.weight
		joined++
	}
	fmt.Println(total, joined, n-joined)
}
