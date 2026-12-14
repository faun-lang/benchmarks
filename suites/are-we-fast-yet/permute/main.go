// Permute: walk every permutation of seven numbers by swapping in place, as many times as asked.
// A Go translation of Are We Fast Yet's benchmarks/C++/src/permute.h (MIT), changed to take its number of iterations as an argument.
package main

import (
	"fmt"
	"os"
	"strconv"
)

type permute struct {
	count    int
	checksum int
	v        []int
}

func (p *permute) benchmark() int {
	p.count = 0
	p.checksum = 0
	p.v = []int{0, 1, 2, 3, 4, 5, 6}
	p.permute(7)
	return p.checksum
}

func (p *permute) verifyResult(result int) bool {
	return result == 720 && p.count == 8660
}

func (p *permute) permute(n int) {
	p.count++
	if n != 1 {
		p.permute(n - 1)
		for i := n - 2; i >= 0; i-- {
			p.swap(n-1, i)
			p.permute(n - 1)
			p.swap(n-1, i)
		}
	} else {
		p.checksum = ((p.checksum * 31) + p.v[0]) & 65535
	}
}

func (p *permute) swap(i, j int) {
	p.v[i], p.v[j] = p.v[j], p.v[i]
}

func main() {
	iterations := 0
	if len(os.Args) > 1 {
		iterations, _ = strconv.Atoi(os.Args[1])
	}
	if iterations <= 0 {
		fmt.Fprintln(os.Stderr, "usage: permute ITERATIONS")
		os.Exit(2)
	}
	var p permute
	total := 0
	for range iterations {
		result := p.benchmark()
		if !p.verifyResult(result) {
			fmt.Println("Benchmark failed with incorrect result")
			os.Exit(1)
		}
		total += result
	}
	fmt.Printf("ok\n%d\n", total)
}
