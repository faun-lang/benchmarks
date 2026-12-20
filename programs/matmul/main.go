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
		row := c[i*n : i*n+n]
		for k, x := range a[i*n : i*n+n] {
			for j, y := range b[k*n : k*n+n] {
				// float64(…) rounds the product, so that Go does not fuse it with the addition, as no other language does.
				row[j] += float64(x * y)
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
