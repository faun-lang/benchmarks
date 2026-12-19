// Msort: sort a hundred linked lists of random numbers with Haskell's merge sort, each from a seed of its own.
// A Go translation of Koka's test/fip/src/msort/msort-std.kk (Apache-2.0), changed to take its size as an argument,
// to sort a fixed hundred lists, round i's made from seed i, to hold unsigned 32-bit numbers, and to keep the runs in a slice.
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

func reverse(list *Node) *Node {
	var done *Node
	for list != nil {
		next := list.next
		list.next = done
		done = list
		list = next
	}
	return done
}

// Copies the list into runs: each strictly descending run is reversed as it is
// copied, and each ascending one is copied backwards and then reversed.
func sequences(xs *Node) []*Node {
	var runs []*Node
	for xs != nil {
		chain := &Node{value: xs.value}
		b := xs.next
		descending := b != nil && xs.value > b.value
		for b != nil && descending == (chain.value > b.value) {
			chain = &Node{value: b.value, next: chain}
			b = b.next
		}
		if !descending {
			chain = reverse(chain)
		}
		runs = append(runs, chain)
		xs = b
	}
	return runs
}

func merge(xs, ys *Node) *Node {
	var head *Node
	tail := &head
	for xs != nil && ys != nil {
		if xs.value > ys.value {
			*tail = ys
			ys = ys.next
		} else {
			*tail = xs
			xs = xs.next
		}
		tail = &(*tail).next
	}
	if xs != nil {
		*tail = xs
	} else {
		*tail = ys
	}
	return head
}

func mergePairs(runs []*Node) []*Node {
	merged := make([]*Node, 0, len(runs)/2+1)
	for i := 0; i < len(runs); i += 2 {
		if i+1 < len(runs) {
			merged = append(merged, merge(runs[i], runs[i+1]))
		} else {
			merged = append(merged, runs[i])
		}
	}
	return merged
}

func mergeAll(runs []*Node) *Node {
	if len(runs) == 0 {
		return nil
	}
	for len(runs) > 1 {
		runs = mergePairs(runs)
	}
	return runs[0]
}

func last(list *Node, fallback uint32) uint32 {
	for ; list != nil; list = list.next {
		fallback = list.value
	}
	return fallback
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: msort SIZE")
		os.Exit(2)
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		fmt.Fprintln(os.Stderr, "usage: msort SIZE")
		os.Exit(2)
	}
	var total uint32
	for i := 1; i <= 100; i++ {
		total += last(mergeAll(sequences(randList(n, uint32(i)))), 0)
	}
	fmt.Printf("total: %d\n", total)
}
