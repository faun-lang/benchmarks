// Quicksort: sort numbers, and print the smallest, the middle and the largest.
package main

import (
	"bufio"
	"cmp"
	"fmt"
	"log"
	"os"
	"strconv"
)

func sort[T cmp.Ordered](items []T) {
	if len(items) < 2 {
		return
	}
	middle := 0
	for i := 1; i < len(items); i++ {
		if items[i] < items[0] {
			middle++
			items[i], items[middle] = items[middle], items[i]
		}
	}
	items[0], items[middle] = items[middle], items[0]
	sort(items[:middle])
	sort(items[middle+1:])
}

func main() {
	var numbers []uint64
	lines := bufio.NewScanner(os.Stdin)
	for lines.Scan() {
		number, err := strconv.ParseUint(lines.Text(), 10, 64)
		if err != nil {
			log.Fatal(err)
		}
		numbers = append(numbers, number)
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}
	sort(numbers)
	for _, at := range []int{0, len(numbers) / 2, len(numbers) - 1} {
		fmt.Println(numbers[at])
	}
}
