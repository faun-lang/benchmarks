// LU: factor a matrix into lower and upper triangles in place, without
// pivoting, after PolyBench/C 4.2.1's linear-algebra/solvers/lu (OSU), the
// matrix made from the round's number each round.
// A product taken from another value is rounded with float64(…), which keeps
// Go from fusing the two into one instruction, as no other language does.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const rounds = 2

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	A := make([]float64, n*n)
	// Each value, in millionths, cut to a whole number and summed.
	checksum := int64(0)
	for r := range rounds {
		// Diagonally dominant, so that it factors without pivoting.
		for i := range n {
			for j := range n {
				if i == j {
					A[i*n+j] = float64(n)
				} else {
					A[i*n+j] = float64((i+j+r)%n) / float64(n)
				}
			}
		}
		for i := range n {
			for j := 0; j < i; j++ {
				for k := 0; k < j; k++ {
					A[i*n+j] -= float64(A[i*n+k] * A[k*n+j])
				}
				A[i*n+j] /= A[j*n+j]
			}
			for j := i; j < n; j++ {
				for k := 0; k < i; k++ {
					A[i*n+j] -= float64(A[i*n+k] * A[k*n+j])
				}
			}
		}
		for _, v := range A {
			checksum += int64(v * 1000000)
		}
	}
	fmt.Printf("%d\n%d\n", n, checksum)
}
