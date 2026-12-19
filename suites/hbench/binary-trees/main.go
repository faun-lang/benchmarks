// Binary trees: build perfect binary trees of each depth and count their nodes, many times over, while one long-lived tree stays alive.
// hbench's benchmarks/08_binary_trees/bench.go (BSD-3-Clause), changed only to take its size as its argument.
package main

import (
	"fmt"
	"os"
	"strconv"
)

type Node struct {
	left  *Node
	right *Node
}

func makeTree(depth int) *Node {
	if depth > 0 {
		return &Node{
			left:  makeTree(depth - 1),
			right: makeTree(depth - 1),
		}
	}
	return &Node{}
}

func checkTree(n *Node) int64 {
	if n.left == nil {
		return 1
	}
	return 1 + checkTree(n.left) + checkTree(n.right)
}

func main() {
	const minDepth = 4
	maxDepth := 16
	if len(os.Args) > 1 {
		maxDepth, _ = strconv.Atoi(os.Args[1])
	}
	stretchDepth := maxDepth + 1

	stretch := makeTree(stretchDepth)
	stretchCheck := checkTree(stretch)
	stretch = nil

	longLived := makeTree(maxDepth)

	var totalCheck int64
	for depth := minDepth; depth <= maxDepth; depth += 2 {
		iterations := 1 << uint(maxDepth-depth+minDepth)
		var check int64
		for i := 0; i < iterations; i++ {
			t := makeTree(depth)
			check += checkTree(t)
		}
		totalCheck += check
	}

	longCheck := checkTree(longLived)

	fmt.Printf("RESULT=%d:%d:%d\n", stretchCheck, totalCheck, longCheck)
}
