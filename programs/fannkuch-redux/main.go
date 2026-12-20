// Fannkuch-redux: count the flips of every permutation's front until 0 comes first.
package main

import (
	"fmt"
	"os"
	"slices"
	"strconv"
)

func flips(perm, order []int) int {
	copy(perm, order)
	flips := 0
	for perm[0] != 0 {
		slices.Reverse(perm[:perm[0]+1])
		flips++
	}
	return flips
}

// nextPermutation turns the first i + 1 elements left by one, for the shortest
// prefix that has not yet been turned i + 1 times. It returns false after the last.
func nextPermutation(order, turns []int) bool {
	for i := 1; i < len(order); i++ {
		first := order[0]
		copy(order, order[1:i+1])
		order[i] = first
		turns[i]++
		if turns[i] <= i {
			return true
		}
		turns[i] = 0
	}
	return false
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	order := make([]int, n)
	for i := range order {
		order[i] = i
	}
	turns := make([]int, n)
	perm := make([]int, n)
	checksum, maxFlips := 0, 0
	for index := 0; ; index++ {
		count := flips(perm, order)
		if index%2 == 0 {
			checksum += count
		} else {
			checksum -= count
		}
		maxFlips = max(maxFlips, count)
		if !nextPermutation(order, turns) {
			break
		}
	}
	fmt.Printf("%d\nPfannkuchen(%d) = %d\n", checksum, n, maxFlips)
}
