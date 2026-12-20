// Graph: add random edges to a graph one at a time, then search it breadth first from a few vertices.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const (
	edgesPerVertex = 4
	sources        = 4
)

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	// SplitMix64, reduced below n.
	var seed uint64
	random := func() int {
		seed += 0x9e3779b97f4a7c15
		z := seed
		z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
		z = (z ^ z>>27) * 0x94d049bb133111eb
		return int((z ^ z>>31) % uint64(n))
	}
	graph := make([][]int32, n)
	for range n * edgesPerVertex {
		a, b := random(), random()
		graph[a] = append(graph[a], int32(b))
		graph[b] = append(graph[b], int32(a))
	}

	distances := make([]int32, n)
	queue := make([]int32, 0, n)
	for range sources {
		source := random()
		for v := range distances {
			distances[v] = -1
		}
		distances[source] = 0
		queue = append(queue[:0], int32(source))
		var total uint64
		for head := 0; head < len(queue); head++ {
			vertex := queue[head]
			total += uint64(distances[vertex])
			for _, next := range graph[vertex] {
				if distances[next] < 0 {
					distances[next] = distances[vertex] + 1
					queue = append(queue, next)
				}
			}
		}
		fmt.Println(len(queue), total)
	}
}
