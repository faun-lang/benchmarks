// Fannkuch-redux: for every permutation, count the flips that bring 0 first.
package main

import (
	"fmt"
	"log"
	"os"
	"slices"
	"strconv"
)

func flips(permutation, scratch []int) int {
	copy(scratch, permutation)
	flips := 0
	for scratch[0] != 0 {
		slices.Reverse(scratch[:scratch[0]+1])
		flips++
	}
	return flips
}

func fannkuch(n int) (checksum, most int) {
	permutation := make([]int, n)
	scratch := make([]int, n)
	count := make([]int, n) // how many turns each prefix has left
	for i := range n {
		permutation[i] = i
		count[i] = i + 1
	}
	for even := true; ; even = !even {
		flipped := flips(permutation, scratch)
		most = max(most, flipped)
		if even {
			checksum += flipped
		} else {
			checksum -= flipped
		}

		for r := 1; ; r++ {
			if r == n {
				return checksum, most
			}
			first := permutation[0]
			copy(permutation[:r], permutation[1:r+1])
			permutation[r] = first
			count[r]--
			if count[r] > 0 {
				break
			}
			count[r] = r + 1
		}
	}
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: fannkuch-redux N")
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	checksum, most := fannkuch(n)
	fmt.Printf("%d\nPfannkuchen(%d) = %d\n", checksum, n, most)
}
