// Fasta: three DNA records, sixty bases to a line. The first repeats the ALU
// sequence; the other two draw bases at given frequencies from one linear
// congruential generator.
package main

import (
	"bufio"
	"log"
	"os"
	"strconv"
)

const alu = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG" +
	"GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA" +
	"CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT" +
	"ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA" +
	"GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG" +
	"AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC" +
	"AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA"

type share struct {
	base byte
	p    float64
}

var iub = []share{
	{'a', 0.27}, {'c', 0.12}, {'g', 0.12}, {'t', 0.27},
	{'B', 0.02}, {'D', 0.02}, {'H', 0.02}, {'K', 0.02},
	{'M', 0.02}, {'N', 0.02}, {'R', 0.02}, {'S', 0.02},
	{'V', 0.02}, {'W', 0.02}, {'Y', 0.02},
}

var homoSapiens = []share{
	{'a', 0.3029549426680},
	{'c', 0.1979883004921},
	{'g', 0.1975473066391},
	{'t', 0.3015094502008},
}

const line = 60

var seed uint32 = 42

// The generator, drawing a number below one as the game's C does, in single
// precision.
func random() float64 {
	seed = (seed*3877 + 29573) % 139968
	return float64(float32(seed) / 139968)
}

// writeBases writes n bases from next, sixty to a line.
func writeBases(out *bufio.Writer, n int, next func() byte) {
	for i := range n {
		out.WriteByte(next())
		if i%line == line-1 {
			out.WriteByte('\n')
		}
	}
	if n%line != 0 {
		out.WriteByte('\n')
	}
}

// pick finds the first base whose share of the cumulative frequencies holds v.
func pick(table []share, v float64) byte {
	for _, s := range table[:len(table)-1] {
		v -= s.p
		if v < 0 {
			return s.base
		}
	}
	return table[len(table)-1].base
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: fasta N")
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	out := bufio.NewWriter(os.Stdout)
	defer out.Flush()
	out.WriteString(">ONE Homo sapiens alu\n")
	at := 0
	writeBases(out, 2*n, func() byte {
		at++
		return alu[(at-1)%len(alu)]
	})
	out.WriteString(">TWO IUB ambiguity codes\n")
	writeBases(out, 3*n, func() byte { return pick(iub, random()) })
	out.WriteString(">THREE Homo sapiens frequency\n")
	writeBases(out, 5*n, func() byte { return pick(homoSapiens, random()) })
}
