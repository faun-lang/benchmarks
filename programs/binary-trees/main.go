// Binary trees: build perfect binary trees and count their nodes, each node allocated on its own.
package main

import (
	"fmt"
	"os"
	"strconv"
)

type node struct {
	left, right *node
}

func tree(depth int) *node {
	if depth == 0 {
		return &node{}
	}
	return &node{tree(depth - 1), tree(depth - 1)}
}

func (n *node) count() int {
	if n.left == nil {
		return 1
	}
	return 1 + n.left.count() + n.right.count()
}

func main() {
	const minDepth = 4
	n, _ := strconv.Atoi(os.Args[1])
	maxDepth := max(n, minDepth+2)

	fmt.Printf("stretch tree of depth %d\t check: %d\n", maxDepth+1, tree(maxDepth+1).count())

	longLived := tree(maxDepth)
	for depth := minDepth; depth <= maxDepth; depth += 2 {
		trees := 1 << (maxDepth - depth + minDepth)
		nodes := 0
		for range trees {
			nodes += tree(depth).count()
		}
		fmt.Printf("%d\t trees of depth %d\t check: %d\n", trees, depth, nodes)
	}
	fmt.Printf("long lived tree of depth %d\t check: %d\n", maxDepth, longLived.count())
}
