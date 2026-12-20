// Jacobi-2d: average each point of a grid with its four neighbours, into a second grid and back.
package main

import (
	"fmt"
	"os"
	"strconv"
)

func step(n int, from, to []float64) {
	for i := 1; i < n-1; i++ {
		for j := 1; j < n-1; j++ {
			to[i*n+j] = 0.2 * (from[i*n+j] + from[i*n+j-1] + from[i*n+j+1] + from[(i+1)*n+j] + from[(i-1)*n+j])
		}
	}
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	a := make([]float64, n*n)
	b := make([]float64, n*n)
	for i := range n {
		for j := range n {
			a[i*n+j] = float64(i*(j+2)+2) / float64(n)
			b[i*n+j] = float64(i*(j+3)+3) / float64(n)
		}
	}
	for range 100 {
		step(n, a, b)
		step(n, b, a)
	}
	sum := 0.0
	for _, x := range a {
		sum += x
	}
	fmt.Printf("%.6f\n", sum/float64(n)/float64(n))
}
