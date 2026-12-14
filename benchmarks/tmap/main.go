// Tmap: copy a balanced tree of the numbers 1 to n with each number increased, a thousand times, and sum each copy.
// A Go translation of Koka's test/fip/src/tmap/tmap-std.c (Apache-2.0), changed to copy the tree a fixed
// thousand times and to sum in unsigned 32-bit numbers, which wrap where its int overflowed.
package main

import (
	"fmt"
	"os"
	"strconv"
)

type Node struct {
	data        uint32
	left, right *Node
}

func insertRange(start, end int) *Node {
	if start > end {
		return nil
	}
	mid := start + (end-start)/2
	return &Node{
		data:  uint32(mid),
		left:  insertRange(start, mid-1),
		right: insertRange(mid+1, end),
	}
}

func sumTree(root *Node) uint32 {
	if root == nil {
		return 0
	}
	return root.data + sumTree(root.left) + sumTree(root.right)
}

func tmap(root *Node, f func(uint32) uint32) *Node {
	if root == nil {
		return nil
	}
	return &Node{
		left:  tmap(root.left, f),
		data:  f(root.data),
		right: tmap(root.right, f),
	}
}

func increment(x uint32) uint32 {
	return x + 1
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: tmap SIZE")
		os.Exit(2)
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		fmt.Fprintln(os.Stderr, "usage: tmap SIZE")
		os.Exit(2)
	}
	xs := insertRange(1, n)
	var x uint32
	for i := 0; i < 1000; i++ {
		x += sumTree(tmap(xs, increment))
	}
	fmt.Printf("total: %d\n", x)
}
