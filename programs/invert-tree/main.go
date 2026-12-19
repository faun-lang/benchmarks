// Invert tree: build a perfect binary tree, invert a copy of it twice, and
// check that it is the original again.
package main

import (
	"fmt"
	"os"
	"strconv"
)

// A nil Tree is a leaf.
type Tree struct {
	left, right *Tree
	n           uint64
}

// New numbers the nodes from n as a heap numbers them, so no two subtrees are equal.
func New(depth int, n uint64) *Tree {
	if depth == 0 {
		return nil
	}
	return &Tree{New(depth-1, 2*n), New(depth-1, 2*n+1), n}
}

func (t *Tree) Copy() *Tree {
	if t == nil {
		return nil
	}
	return &Tree{t.left.Copy(), t.right.Copy(), t.n}
}

func (t *Tree) Invert() {
	if t == nil {
		return
	}
	t.left, t.right = t.right, t.left
	t.left.Invert()
	t.right.Invert()
}

func (t *Tree) Equal(u *Tree) bool {
	if t == nil || u == nil {
		return t == u
	}
	return t.n == u.n && t.left.Equal(u.left) && t.right.Equal(u.right)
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
	tree := New(depth, 1)
	back := tree.Copy()
	back.Invert()
	back.Invert()
	same := "False"
	if tree.Equal(back) {
		same = "True"
	}
	fmt.Printf("Depth %d: %d nodes, inverted twice is the same: %s\n", depth, tree.Len(), same)
}
