// Datalog: compute the transitive closure of a random graph by semi-naive evaluation.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const block = 64

type pair struct{ x, y uint32 }

var state uint64

func next() uint64 {
	state += 0x9e3779b97f4a7c15
	z := state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func main() {
	n, _ := strconv.ParseUint(os.Args[1], 10, 32)
	edge := map[uint32][]uint32{}
	path := map[pair]struct{}{}
	var delta []pair
	var checksum uint64
	add := func(p pair) {
		if _, found := path[p]; !found {
			path[p] = struct{}{}
			delta = append(delta, p)
			checksum += uint64(p.x) * uint64(p.y)
		}
	}
	for x := range uint32(n) {
		start := x / block * block
		size := min(uint32(n)-start, block)
		for range next()%3 + 1 {
			y := start + uint32(next()%uint64(size))
			edge[x] = append(edge[x], y)
			add(pair{x, y})
		}
	}

	rounds := 0
	for len(delta) > 0 {
		rounds++
		joined := delta
		delta = nil
		for _, p := range joined {
			for _, z := range edge[p.y] {
				add(pair{p.x, z})
			}
		}
	}
	fmt.Println(len(path), rounds, checksum)
}
