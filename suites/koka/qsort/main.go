// Qsort: sort a hundred linked lists of random numbers with quicksort, each from a seed of its own.
// A Go translation of Koka's test/fip/src/qsort/qsort-std.kk (Apache-2.0), changed to take its size as an argument,
// to sort a fixed hundred lists, round i's made from seed i, to hold unsigned 32-bit numbers, and to sort by relinking nodes.
package main

import (
	"fmt"
	"os"
	"strconv"
)

type Node struct {
	value uint32
	next  *Node
}

func randList(n int, seed uint32) *Node {
	var head *Node
	tail := &head
	for i := 0; i < n; i++ {
		seed = 22695477*seed + 1
		*tail = &Node{value: seed}
		tail = &(*tail).next
	}
	return head
}

// Sorts the list and puts it in front of sorted, all of whose numbers are
// at least as large as its own.
func quicksort(xs, sorted *Node) *Node {
	if xs == nil {
		return sorted
	}
	pivot := xs
	var lo, hi *Node
	loTail, hiTail := &lo, &hi
	for y := xs.next; y != nil; y = y.next {
		if y.value < pivot.value {
			*loTail = y
			loTail = &y.next
		} else {
			*hiTail = y
			hiTail = &y.next
		}
	}
	*loTail = nil
	*hiTail = nil
	pivot.next = quicksort(hi, sorted)
	return quicksort(lo, pivot)
}

func last(list *Node, fallback uint32) uint32 {
	for ; list != nil; list = list.next {
		fallback = list.value
	}
	return fallback
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: qsort SIZE")
		os.Exit(2)
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		fmt.Fprintln(os.Stderr, "usage: qsort SIZE")
		os.Exit(2)
	}
	var total uint32
	for i := 1; i <= 100; i++ {
		total += last(quicksort(randList(n, uint32(i)), nil), 0)
	}
	fmt.Printf("total: %d\n", total)
}
