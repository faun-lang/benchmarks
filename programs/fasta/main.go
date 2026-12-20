// Fasta: write a repeated DNA sequence and two random ones, sixty bases to a line.
package main

import (
	"bufio"
	"os"
	"strconv"
)

const alu = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGGGAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGACCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAATACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCAGCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGGAGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCCAGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA"

type weight struct {
	base        byte
	probability float64
}

var iub = []weight{
	{'a', 0.27}, {'c', 0.12}, {'g', 0.12}, {'t', 0.27},
	{'B', 0.02}, {'D', 0.02}, {'H', 0.02}, {'K', 0.02}, {'M', 0.02}, {'N', 0.02},
	{'R', 0.02}, {'S', 0.02}, {'V', 0.02}, {'W', 0.02}, {'Y', 0.02},
}

var homoSapiens = []weight{
	{'a', 0.3029549426680}, {'c', 0.1979883004921}, {'g', 0.1975473066391}, {'t', 0.3015094502008},
}

var seed = 42

func randomFraction() float64 {
	seed = (seed*3877 + 29573) % 139968
	return float64(seed) / 139968
}

func pick(table []weight, fraction float64) byte {
	for _, w := range table {
		fraction -= w.probability
		if fraction < 0 {
			return w.base
		}
	}
	return table[len(table)-1].base
}

func repeat(out *bufio.Writer, sequence string, n int) {
	for i := range n {
		out.WriteByte(sequence[i%len(sequence)])
		if i%60 == 59 {
			out.WriteByte('\n')
		}
	}
	if n%60 != 0 {
		out.WriteByte('\n')
	}
}

func randomBases(out *bufio.Writer, table []weight, n int) {
	for i := range n {
		out.WriteByte(pick(table, randomFraction()))
		if i%60 == 59 {
			out.WriteByte('\n')
		}
	}
	if n%60 != 0 {
		out.WriteByte('\n')
	}
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	out := bufio.NewWriter(os.Stdout)
	defer out.Flush()
	out.WriteString(">ONE Homo sapiens alu\n")
	repeat(out, alu, 2*n)
	out.WriteString(">TWO IUB ambiguity codes\n")
	randomBases(out, iub, 3*n)
	out.WriteString(">THREE Homo sapiens frequency\n")
	randomBases(out, homoSapiens, 5*n)
}
