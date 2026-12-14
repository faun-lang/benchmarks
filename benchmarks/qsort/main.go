// Qsort: sort a linked list of random numbers a hundred times with quicksort.
// A Go translation of Koka's test/fip/src/qsort/qsort-std.kk (Apache-2.0), changed to take its size as an argument,
// to sort the list a fixed hundred times, to hold unsigned 32-bit numbers, and to sort a copy by relinking its nodes.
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

func copyList(list *Node) *Node {
	var head *Node
	tail := &head
	for ; list != nil; list = list.next {
		*tail = &Node{value: list.value}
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
	xs := randList(n, 13)
	var total uint32
	for i := 0; i < 100; i++ {
		total += last(quicksort(copyList(xs), nil), 0)
	}
	fmt.Printf("total: %d\n", total)
}
