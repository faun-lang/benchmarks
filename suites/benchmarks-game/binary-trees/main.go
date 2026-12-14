// Binary trees: build and walk perfect trees, a heap allocation a node.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
)

type Tree struct {
	left, right *Tree
}

func newTree(depth int) *Tree {
	if depth == 0 {
		return &Tree{}
	}
	return &Tree{newTree(depth - 1), newTree(depth - 1)}
}

func (t *Tree) count() int {
	if t.left == nil {
		return 1
	}
	return 1 + t.left.count() + t.right.count()
}

const minDepth = 4

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: binary-trees DEPTH")
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	maxDepth := max(n, minDepth+2)

	stretch := maxDepth + 1
	fmt.Printf("stretch tree of depth %d\t check: %d\n", stretch, newTree(stretch).count())

	longLived := newTree(maxDepth)
	for depth := minDepth; depth <= maxDepth; depth += 2 {
		iterations := 1 << (maxDepth - depth + minDepth)
		check := 0
		for range iterations {
			check += newTree(depth).count()
		}
		fmt.Printf("%d\t trees of depth %d\t check: %d\n", iterations, depth, check)
	}
	fmt.Printf("long lived tree of depth %d\t check: %d\n", maxDepth, longLived.count())
}
