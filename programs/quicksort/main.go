// Quicksort: sort random numbers in place by recursive quicksort.
package main

import (
	"fmt"
	"os"
	"slices"
	"strconv"
)

// Hoare's partition around the middle number, then each part sorted.
func quicksort(numbers []uint64) {
	if len(numbers) < 2 {
		return
	}
	pivot := numbers[(len(numbers)-1)/2]
	i, j := 0, len(numbers)-1
	for {
		for numbers[i] < pivot {
			i++
		}
		for numbers[j] > pivot {
			j--
		}
		if i >= j {
			break
		}
		numbers[i], numbers[j] = numbers[j], numbers[i]
		i++
		j--
	}
	quicksort(numbers[:j+1])
	quicksort(numbers[j+1:])
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	numbers := make([]uint64, n)
	var x uint64
	for i := range numbers {
		x = x*6364136223846793005 + 1442695040888963407
		numbers[i] = x
	}

	quicksort(numbers)
	if !slices.IsSorted(numbers) {
		fmt.Println("not sorted")
		os.Exit(1)
	}
	fmt.Println(numbers[0], numbers[n/2], numbers[n-1])
}
