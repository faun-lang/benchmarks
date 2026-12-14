// Spectral norm: ten rounds of the power method on an infinite matrix's corner.
package main

import (
	"fmt"
	"log"
	"math"
	"os"
	"strconv"
)

func entry(i, j int) float64 {
	return 1 / float64((i+j)*(i+j+1)/2+i+1)
}

func times(u []float64) []float64 {
	product := make([]float64, len(u))
	for i := range product {
		sum := 0.0
		for j, x := range u {
			sum += entry(i, j) * x
		}
		product[i] = sum
	}
	return product
}

func timesTransposed(u []float64) []float64 {
	product := make([]float64, len(u))
	for i := range product {
		sum := 0.0
		for j, x := range u {
			sum += entry(j, i) * x
		}
		product[i] = sum
	}
	return product
}

func dot(u, v []float64) float64 {
	sum := 0.0
	for i, x := range u {
		sum += x * v[i]
	}
	return sum
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: spectral-norm N")
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	u := make([]float64, n)
	for i := range u {
		u[i] = 1
	}
	var v []float64
	for range 10 {
		v = timesTransposed(times(u))
		u = timesTransposed(times(v))
	}
	fmt.Printf("%.9f\n", math.Sqrt(dot(u, v)/dot(v, v)))
}
