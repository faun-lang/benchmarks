// Matmul: multiply two n-by-n matrices of doubles, row by row in i-k-j order, and print the trace and a sample of the product.
// hbench's benchmarks/03_matmul/bench.go (BSD-3-Clause), changed to take its size as its argument and to round each product with float64(…), which keeps Go from fusing it with an addition, as no other language does.
package main

import (
	"fmt"
	"os"
	"strconv"
)

func runMatmul(n int) (int64, int64) {
	nn := n * n
	a := make([]float64, nn)
	b := make([]float64, nn)
	c := make([]float64, nn)

	for i := 0; i < n; i++ {
		for j := 0; j < n; j++ {
			a[i*n+j] = (float64((i*131+j*17)%1024) - 512.0) / 512.0
			b[i*n+j] = (float64((i*37+j*97)%1024) - 512.0) / 512.0
		}
	}

	for i := 0; i < n; i++ {
		ci := c[i*n : i*n+n]
		for k := 0; k < n; k++ {
			aik := a[i*n+k]
			bk := b[k*n : k*n+n]
			for j := 0; j < n; j++ {
				ci[j] += float64(aik * bk[j])
			}
		}
	}

	trace := 0.0
	for i := 0; i < n; i++ {
		trace += c[i*n+i]
	}
	sample := 0.0
	for idx := 0; idx < nn; idx += 7 {
		sample += c[idx]
	}

	trAdj := 0.5
	if trace < 0.0 {
		trAdj = -0.5
	}
	spAdj := 0.5
	if sample < 0.0 {
		spAdj = -0.5
	}
	return int64(float64(trace*1000000.0) + trAdj), int64(float64(sample*1000000.0) + spAdj)
}

func main() {
	n := 512
	if len(os.Args) > 1 {
		n, _ = strconv.Atoi(os.Args[1])
	}
	tr, sp := runMatmul(n)
	fmt.Printf("RESULT=%d:%d\n", tr, sp)
}
