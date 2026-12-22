// Matmul: multiply two n-by-n matrices of doubles by the plain triple loop.
package main

import (
	"fmt"
	"os"
	"strconv"
)

func generate(n int) []float64 {
	a := make([]float64, n*n)
	scale := 1 / float64(n) / float64(n)
	for i := range n {
		for j := range n {
			a[i*n+j] = scale * float64(i-j) * float64(i+j)
		}
	}
	return a
}

func multiply(n int, a, b []float64) []float64 {
	c := make([]float64, n*n)
	for i := range n {
		for k := range n {
			for j := range n {
				// float64(…) rounds the product, so that Go does not fuse it with the addition.
				c[i*n+j] += float64(a[i*n+k] * b[k*n+j])
			}
		}
	}
	return c
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	a, b := generate(n), generate(n)
	c := multiply(n, a, b)
	fmt.Printf("%.6f\n", c[n/2*n+n/2])
}
