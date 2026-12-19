// Correlation: the correlation matrix of a data set's columns, after
// PolyBench/C 4.2.1's datamining/correlation (OSU), the data made from the
// round's number each round.
// A product added to another value is rounded with float64(…), which keeps
// Go from fusing the two into one instruction, as no other language does.
package main

import (
	"fmt"
	"math"
	"os"
	"strconv"
)

const rounds = 2

func main() {
	// As many columns as rows.
	m, _ := strconv.Atoi(os.Args[1])
	n := m
	floatN, eps := float64(n), 0.1
	data, corr := make([]float64, n*m), make([]float64, m*m)
	mean, stddev := make([]float64, m), make([]float64, m)
	// Each value, in millionths, cut to a whole number and summed.
	checksum := int64(0)
	for r := range rounds {
		for i := range n {
			for j := range m {
				data[i*m+j] = float64((i*j+r)%m) / float64(m)
			}
		}
		for j := range m {
			mean[j] = 0.0
			for i := range n {
				mean[j] += data[i*m+j]
			}
			mean[j] /= floatN
		}
		for j := range m {
			stddev[j] = 0.0
			for i := range n {
				stddev[j] += float64((data[i*m+j] - mean[j]) * (data[i*m+j] - mean[j]))
			}
			stddev[j] /= floatN
			stddev[j] = math.Sqrt(stddev[j])
			if stddev[j] <= eps {
				stddev[j] = 1.0
			}
		}
		for i := range n {
			for j := range m {
				data[i*m+j] -= mean[j]
				data[i*m+j] /= math.Sqrt(floatN) * stddev[j]
			}
		}
		for i := 0; i < m-1; i++ {
			corr[i*m+i] = 1.0
			for j := i + 1; j < m; j++ {
				corr[i*m+j] = 0.0
				for k := range n {
					corr[i*m+j] += float64(data[k*m+i] * data[k*m+j])
				}
				corr[j*m+i] = corr[i*m+j]
			}
		}
		corr[(m-1)*m+m-1] = 1.0
		for _, v := range corr {
			checksum += int64(v * 1000000)
		}
	}
	fmt.Printf("%d\n%d\n", m, checksum)
}
