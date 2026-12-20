// Rbtree: insert keys into a left-leaning red-black tree, then count the true values.
package main

import (
	"fmt"
	"os"
	"strconv"
)

type node struct {
	key         int
	value, red  bool
	left, right *node
}

func isRed(n *node) bool { return n != nil && n.red }

func rotateLeft(n *node) *node {
	right := n.right
	n.right = right.left
	right.left = n
	right.red = n.red
	n.red = true
	return right
}

func rotateRight(n *node) *node {
	left := n.left
	n.left = left.right
	left.right = n
	left.red = n.red
	n.red = true
	return left
}

func insert(n *node, key int, value bool) *node {
	if n == nil {
		return &node{key: key, value: value, red: true}
	}
	switch {
	case key < n.key:
		n.left = insert(n.left, key, value)
	case key > n.key:
		n.right = insert(n.right, key, value)
	default:
		n.value = value
	}

	if isRed(n.right) && !isRed(n.left) {
		n = rotateLeft(n)
	}
	if isRed(n.left) && isRed(n.left.left) {
		n = rotateRight(n)
	}
	if isRed(n.left) && isRed(n.right) {
		n.red = true
		n.left.red, n.right.red = false, false
	}
	return n
}

func count(n *node) int {
	if n == nil {
		return 0
	}
	c := count(n.left) + count(n.right)
	if n.value {
		c++
	}
	return c
}

func height(n *node) int {
	if n == nil {
		return 0
	}
	return 1 + max(height(n.left), height(n.right))
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	var tree *node
	for key := n - 1; key >= 0; key-- {
		tree = insert(tree, key, key%10 == 0)
		tree.red = false
	}
	fmt.Println(count(tree), height(tree))
}
