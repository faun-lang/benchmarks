// Seidel-2d: a nine-point stencil averaged in place, each point from its
// neighbours already updated above and to the left, for a number of time
// steps, after PolyBench/C 4.2.1's stencils/seidel-2d (OSU), its input made
// from the round's number each round.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const rounds = 4
const tsteps = 20

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	A := make([]float64, n*n)
	// Each value, in millionths, cut to a whole number and summed.
	checksum := int64(0)
	for r := range rounds {
		for i := range n {
			for j := range n {
				A[i*n+j] = float64(i*(j+2)+2+r) / float64(n)
			}
		}
		for range tsteps {
			for i := 1; i <= n-2; i++ {
				for j := 1; j <= n-2; j++ {
					A[i*n+j] = (A[(i-1)*n+j-1] + A[(i-1)*n+j] + A[(i-1)*n+j+1] +
						A[i*n+j-1] + A[i*n+j] + A[i*n+j+1] +
						A[(i+1)*n+j-1] + A[(i+1)*n+j] + A[(i+1)*n+j+1]) / 9.0
				}
			}
		}
		for _, v := range A {
			checksum += int64(v * 1000000)
		}
	}
	fmt.Printf("%d\n%d\n", n, checksum)
}
