// Perfect tree: build a perfect binary tree, and count its nodes.
package main

import (
	"fmt"
	"os"
	"strconv"
)

// A nil Tree is a leaf.
type Tree struct {
	left, right *Tree
}

func New(depth int) *Tree {
	if depth == 0 {
		return nil
	}
	return &Tree{New(depth - 1), New(depth - 1)}
}

// Len counts every node, the leaves among them.
func (t *Tree) Len() uint64 {
	if t == nil {
		return 1
	}
	return 1 + t.left.Len() + t.right.Len()
}

func main() {
	depth := 10
	if len(os.Args) > 1 {
		depth, _ = strconv.Atoi(os.Args[1])
	}
	tree := New(depth)
	fmt.Printf("Depth %d: %d nodes\n", depth, tree.Len())
}
