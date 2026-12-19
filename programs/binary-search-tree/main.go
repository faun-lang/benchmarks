// Binary search tree: insert numbers into a tree, and print its size and height.
package main

import (
	"bufio"
	"cmp"
	"fmt"
	"log"
	"os"
	"strconv"
)

// A nil Tree is an empty one.
type Tree[T cmp.Ordered] struct {
	left, right *Tree[T]
	item        T
}

func (t *Tree[T]) Insert(item T) *Tree[T] {
	switch {
	case t == nil:
		return &Tree[T]{item: item}
	case item < t.item:
		t.left = t.left.Insert(item)
	case item > t.item:
		t.right = t.right.Insert(item)
	}
	return t
}

func (t *Tree[T]) Size() int {
	if t == nil {
		return 0
	}
	return t.left.Size() + 1 + t.right.Size()
}

func (t *Tree[T]) Height() int {
	if t == nil {
		return 0
	}
	return 1 + max(t.left.Height(), t.right.Height())
}

func main() {
	var tree *Tree[uint64]
	lines := bufio.NewScanner(os.Stdin)
	for lines.Scan() {
		number, err := strconv.ParseUint(lines.Text(), 10, 64)
		if err != nil {
			log.Fatal(err)
		}
		tree = tree.Insert(number)
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}
	fmt.Printf("size %d\nheight %d\n", tree.Size(), tree.Height())
}
