// Jacobi-2d: a five-point stencil averaged from one grid into another and
// back, for a number of time steps, after PolyBench/C 4.2.1's
// stencils/jacobi-2d (OSU), its input made from the round's number each round.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const rounds = 4
const tsteps = 100

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	A, B := make([]float64, n*n), make([]float64, n*n)
	// Each value, in millionths, cut to a whole number and summed.
	checksum := int64(0)
	for r := range rounds {
		for i := range n {
			for j := range n {
				A[i*n+j] = float64(i*(j+2)+2+r) / float64(n)
				B[i*n+j] = float64(i*(j+3)+3+r) / float64(n)
			}
		}
		for range tsteps {
			for i := 1; i < n-1; i++ {
				for j := 1; j < n-1; j++ {
					B[i*n+j] = 0.2 * (A[i*n+j] + A[i*n+j-1] + A[i*n+1+j] + A[(1+i)*n+j] + A[(i-1)*n+j])
				}
			}
			for i := 1; i < n-1; i++ {
				for j := 1; j < n-1; j++ {
					A[i*n+j] = 0.2 * (B[i*n+j] + B[i*n+j-1] + B[i*n+1+j] + B[(1+i)*n+j] + B[(i-1)*n+j])
				}
			}
		}
		for _, v := range A {
			checksum += int64(v * 1000000)
		}
	}
	fmt.Printf("%d\n%d\n", n, checksum)
}
