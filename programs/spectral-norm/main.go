// Spectral norm: estimate the largest singular value of an infinite matrix by the power method.
package main

import (
	"fmt"
	"math"
	"os"
	"strconv"
)

// A product added to another value is rounded with float64(…), which keeps
// Go from fusing the two into one instruction, as no other language does.

func entry(i, j int) float64 {
	return 1 / float64((i+j)*(i+j+1)/2+i+1)
}

func times(u, out []float64) {
	for i := range out {
		out[i] = 0
		for j := range u {
			out[i] += float64(entry(i, j) * u[j])
		}
	}
}

func timesTransposed(u, out []float64) {
	for i := range out {
		out[i] = 0
		for j := range u {
			out[i] += float64(entry(j, i) * u[j])
		}
	}
}

func timesBoth(u, out []float64) {
	v := make([]float64, len(u))
	times(u, v)
	timesTransposed(v, out)
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	u := make([]float64, n)
	for i := range u {
		u[i] = 1
	}
	v := make([]float64, n)
	for range 10 {
		timesBoth(u, v)
		timesBoth(v, u)
	}
	var uv, vv float64
	for i := range n {
		uv += float64(u[i] * v[i])
		vv += float64(v[i] * v[i])
	}
	fmt.Printf("%.9f\n", math.Sqrt(uv/vv))
}
