// K-nucleotide: count the runs of bases in a DNA sequence with a hash map,
// each run keyed by its bases packed two bits apiece.
package main

import (
	"bufio"
	"cmp"
	"fmt"
	"io"
	"log"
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
	case 'T', 't':
		return 3
	}
	panic(fmt.Sprintf("not a base: %q", base))
}

// readThird returns the bases of the sequence named ">THREE", as their codes.
func readThird(input io.Reader) ([]byte, error) {
	var codes []byte
	found := false
	scanner := bufio.NewScanner(input)
	for scanner.Scan() {
		line := scanner.Bytes()
		if found {
			for _, base := range line {
				codes = append(codes, code(base))
			}
		} else {
			found = strings.HasPrefix(string(line), ">THREE")
		}
	}
	return codes, scanner.Err()
}

// count returns how often each run of k bases occurs.
func count(codes []byte, k int) map[uint64]uint32 {
	mask := uint64(1)<<(2*k) - 1
	counts := make(map[uint64]uint32)
	var key uint64
	for i, code := range codes {
		key = (key<<2 | uint64(code)) & mask
		if i+1 >= k {
			counts[key]++
		}
	}
	return counts
}

func name(key uint64, k int) string {
	bases := make([]byte, k)
	for i := range bases {
		bases[k-1-i] = "ACGT"[key>>(2*i)&3]
	}
	return string(bases)
}

func printShares(codes []byte, k int) {
	type entry struct {
		key   uint64
		count uint32
	}
	var entries []entry
	for key, count := range count(codes, k) {
		entries = append(entries, entry{key, count})
	}
	slices.SortFunc(entries, func(a, b entry) int {
		return cmp.Or(cmp.Compare(b.count, a.count), cmp.Compare(a.key, b.key))
	})
	total := float64(len(codes) - k + 1)
	for _, e := range entries {
		fmt.Printf("%s %.3f\n", name(e.key, k), 100*float64(e.count)/total)
	}
	fmt.Println()
}

func printOccurrences(codes []byte, run string) {
	var key uint64
	for _, base := range []byte(run) {
		key = key<<2 | uint64(code(base))
	}
	fmt.Printf("%d\t%s\n", count(codes, len(run))[key], run)
}

func main() {
	codes, err := readThird(os.Stdin)
	if err != nil {
		log.Fatal(err)
	}
	printShares(codes, 1)
	printShares(codes, 2)
	for _, run := range []string{"GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"} {
		printOccurrences(codes, run)
	}
}
