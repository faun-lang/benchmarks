// Sort shapes: sort random, repetitive, ascending and descending numbers with the library's sort.
package main

import (
	"fmt"
	"os"
	"slices"
	"strconv"
)

type shape int

const (
	random shape = iota
	duplicates
	ascending
	descending
)

func numbers(n int, s shape) []uint64 {
	numbers := make([]uint64, n)
	seed := uint64(42)
	for i := range numbers {
		seed = seed * 48271 % 2147483647
		switch s {
		case random:
			numbers[i] = seed
		case duplicates:
			numbers[i] = seed % 7
		case ascending:
			numbers[i] = uint64(i)
		case descending:
			numbers[i] = uint64(n - i)
		}
	}
	return numbers
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	for _, s := range []shape{random, duplicates, ascending, descending} {
		numbers := numbers(n, s)
		slices.Sort(numbers)
		var checksum uint64
		for i, x := range numbers {
			checksum += x * uint64(i+1)
		}
		fmt.Println(checksum)
	}
}
