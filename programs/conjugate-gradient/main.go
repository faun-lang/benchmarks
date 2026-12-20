// Conjugate gradient: solve a sparse symmetric system stored in compressed rows.
package main

import (
	"fmt"
	"math"
	"os"
	"strconv"
)

const rounds = 20

var state uint64

// SplitMix64.
func next() uint64 {
	state += 0x9e3779b97f4a7c15
	z := state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func fraction() float64 {
	return float64(next()>>11) * 0x1p-53
}

type edge struct {
	from, to int
	weight   float64
}

// Row i's entries are columns[starts[i]:starts[i+1]], its diagonal first.
type matrix struct {
	starts, columns []int
	values          []float64
}

func randomMatrix(n int) matrix {
	var edges []edge
	for range 4 * n {
		i := int(next() % uint64(n))
		j := int(next() % uint64(n))
		w := fraction()
		if i != j {
			edges = append(edges, edge{i, j, w})
		}
	}

	starts := make([]int, n+1)
	for i := range n {
		starts[i+1] = 1
	}
	for _, e := range edges {
		starts[e.from+1]++
		starts[e.to+1]++
	}
	for i := range n {
		starts[i+1] += starts[i]
	}
	columns := make([]int, starts[n])
	values := make([]float64, starts[n])
	filled := make([]int, n)
	for i := range n {
		filled[i] = starts[i] + 1
	}
	for _, e := range edges {
		columns[filled[e.from]] = e.to
		values[filled[e.from]] = -e.weight
		filled[e.from]++
		columns[filled[e.to]] = e.from
		values[filled[e.to]] = -e.weight
		filled[e.to]++
	}
	for i := range n {
		sum := 0.0
		for _, value := range values[starts[i]+1 : starts[i+1]] {
			sum -= value
		}
		columns[starts[i]] = i
		values[starts[i]] = 1 + sum
	}
	return matrix{starts, columns, values}
}

func (a matrix) multiply(p, q []float64) {
	for i := range q {
		sum := 0.0
		for k := a.starts[i]; k < a.starts[i+1]; k++ {
			sum += float64(a.values[k] * p[a.columns[k]])
		}
		q[i] = sum
	}
}

func dot(u, v []float64) float64 {
	sum := 0.0
	for i := range u {
		sum += float64(u[i] * v[i])
	}
	return sum
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	a := randomMatrix(n)
	x := make([]float64, n)
	r := make([]float64, n)
	p := make([]float64, n)
	q := make([]float64, n)
	for i := range n {
		r[i] = fraction()
		p[i] = r[i]
	}

	rr := dot(r, r)
	for range rounds {
		a.multiply(p, q)
		alpha := rr / dot(p, q)
		for i := range n {
			x[i] += float64(alpha * p[i])
			r[i] -= float64(alpha * q[i])
		}
		nextRR := dot(r, r)
		beta := nextRR / rr
		for i := range n {
			p[i] = r[i] + float64(beta*p[i])
		}
		rr = nextRR
	}

	sum := 0.0
	for _, value := range x {
		sum += value
	}
	fmt.Printf("residual %.9f\nsum %.9f\n", math.Sqrt(rr), sum)
}
