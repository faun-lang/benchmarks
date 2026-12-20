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

type Tree[T cmp.Ordered] struct {
	left, right *Tree[T]
	item        T
}

func (t *Tree[T]) insert(item T) *Tree[T] {
	switch {
	case t == nil:
		return &Tree[T]{item: item}
	case item < t.item:
		t.left = t.left.insert(item)
	case item > t.item:
		t.right = t.right.insert(item)
	}
	return t
}

func (t *Tree[T]) size() int {
	if t == nil {
		return 0
	}
	return t.left.size() + 1 + t.right.size()
}

func (t *Tree[T]) height() int {
	if t == nil {
		return 0
	}
	return 1 + max(t.left.height(), t.right.height())
}

func main() {
	var tree *Tree[uint64]
	lines := bufio.NewScanner(os.Stdin)
	for lines.Scan() {
		number, err := strconv.ParseUint(lines.Text(), 10, 64)
		if err != nil {
			log.Fatal(err)
		}
		tree = tree.insert(number)
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}
	fmt.Printf("size %d\nheight %d\n", tree.size(), tree.height())
}
