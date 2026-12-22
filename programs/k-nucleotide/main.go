// K-nucleotide: count every run of k bases of a DNA sequence in a hash map.
package main

import (
	"bufio"
	"cmp"
	"fmt"
	"os"
	"slices"
	"strings"
)

func code(base byte) byte {
	switch base {
	case 'A', 'a':
		return 0
	case 'C', 'c':
		return 1
	case 'G', 'g':
		return 2
	}
	return 3
}

// count keys each run of k bases by its bases, two bits each.
func count(sequence []byte, k int) map[uint64]int {
	mask := uint64(1)<<(2*k) - 1
	counts := make(map[uint64]int)
	key := uint64(0)
	for i, base := range sequence {
		key = (key<<2 | uint64(base)) & mask
		if i+1 >= k {
			counts[key]++
		}
	}
	return counts
}

func printFrequencies(sequence []byte, k int) {
	counts := count(sequence, k)
	keys := make([]uint64, 0, len(counts))
	for key := range counts {
		keys = append(keys, key)
	}
	slices.SortFunc(keys, func(a, b uint64) int {
		return cmp.Or(cmp.Compare(counts[b], counts[a]), cmp.Compare(a, b))
	})
	total := float64(len(sequence) - k + 1)
	for _, key := range keys {
		run := make([]byte, k)
		for j := range run {
			run[j] = "ACGT"[key>>(2*(k-1-j))&3]
		}
		fmt.Printf("%s %.3f\n", run, 100*float64(counts[key])/total)
	}
	fmt.Println()
}

func printCount(sequence []byte, run string) {
	key := uint64(0)
	for i := range len(run) {
		key = key<<2 | uint64(code(run[i]))
	}
	fmt.Printf("%d\t%s\n", count(sequence, len(run))[key], run)
}

func main() {
	in := bufio.NewScanner(os.Stdin)
	for in.Scan() && !strings.HasPrefix(in.Text(), ">THREE") {
	}
	var sequence []byte
	for in.Scan() && !strings.HasPrefix(in.Text(), ">") {
		for _, base := range in.Bytes() {
			sequence = append(sequence, code(base))
		}
	}

	printFrequencies(sequence, 1)
	printFrequencies(sequence, 2)
	for _, run := range []string{"GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"} {
		printCount(sequence, run)
	}
}
