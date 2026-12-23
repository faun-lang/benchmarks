// Sorted map: insert, look up, visit in ranges and remove keys in a map that keeps them in order.
package main

import (
	"fmt"
	"math"
	"os"
	"strconv"
)

// Go has no sorted map, so the program has one of its own, an AVL tree, a nil
// pointer standing for an empty one.
type node struct {
	left, right *node
	key, value  uint64
	height      int
}

func (t *node) depth() int {
	if t == nil {
		return 0
	}
	return t.height
}

func (t *node) setHeight() {
	t.height = 1 + max(t.left.depth(), t.right.depth())
}

func (t *node) rotateLeft() *node {
	right := t.right
	t.right, right.left = right.left, t
	t.setHeight()
	right.setHeight()
	return right
}

func (t *node) rotateRight() *node {
	left := t.left
	t.left, left.right = left.right, t
	t.setHeight()
	left.setHeight()
	return left
}

// balance restores the balance of a node whose sides differ in height by two
// at most.
func (t *node) balance() *node {
	switch {
	case t.left.depth() > t.right.depth()+1:
		if t.left.left.depth() < t.left.right.depth() {
			t.left = t.left.rotateLeft()
		}
		return t.rotateRight()
	case t.right.depth() > t.left.depth()+1:
		if t.right.right.depth() < t.right.left.depth() {
			t.right = t.right.rotateRight()
		}
		return t.rotateLeft()
	}
	t.setHeight()
	return t
}

func (t *node) insert(key, value uint64) *node {
	switch {
	case t == nil:
		return &node{key: key, value: value, height: 1}
	case key < t.key:
		t.left = t.left.insert(key, value)
	case key > t.key:
		t.right = t.right.insert(key, value)
	default:
		t.value = value
		return t
	}
	return t.balance()
}

func (t *node) get(key uint64) (value uint64, found bool) {
	for t != nil {
		switch {
		case key < t.key:
			t = t.left
		case key > t.key:
			t = t.right
		default:
			return t.value, true
		}
	}
	return 0, false
}

// takeFirst takes the first node out of a tree that has one, and returns it
// and the rest.
func (t *node) takeFirst() (first, rest *node) {
	if t.left == nil {
		return t, t.right
	}
	first, t.left = t.left.takeFirst()
	return first, t.balance()
}

func (t *node) delete(key uint64) *node {
	switch {
	case t == nil:
		return nil
	case key < t.key:
		t.left = t.left.delete(key)
	case key > t.key:
		t.right = t.right.delete(key)
	case t.right == nil:
		return t.left
	default:
		first, rest := t.right.takeFirst()
		first.left, first.right = t.left, rest
		t = first
	}
	return t.balance()
}

// each visits every entry in order.
func (t *node) each(visit func(key, value uint64)) {
	if t != nil {
		t.left.each(visit)
		visit(t.key, t.value)
		t.right.each(visit)
	}
}

// eachIn visits in order the entries from low up to but not including high.
func (t *node) eachIn(low, high uint64, visit func(key, value uint64)) {
	if t == nil {
		return
	}
	if t.key > low {
		t.left.eachIn(low, high, visit)
	}
	if low <= t.key && t.key < high {
		visit(t.key, t.value)
	}
	if t.key < high {
		t.right.eachIn(low, high, visit)
	}
}

func mix(i uint64) uint64 {
	z := i + 0x9e3779b97f4a7c15
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func main() {
	n, _ := strconv.ParseUint(os.Args[1], 10, 64)
	var tree *node
	for i := range n {
		tree = tree.insert(mix(i), i)
	}
	for j := range n {
		tree = tree.delete(mix(mix(3*n+j) % n))
		tree = tree.insert(mix(n+j), n+j)
	}

	var count, sum uint64
	for j := range n {
		if value, found := tree.get(mix(mix(4*n+j) % (3 * n))); found {
			count++
			sum += value
		}
	}
	fmt.Println("found", count, sum)

	var largest uint64 = math.MaxUint64
	width := largest / n * 10
	count, sum = 0, 0
	for j := range n / 4 {
		low := mix(5*n+j) % (largest - width)
		tree.eachIn(low, low+width, func(_, value uint64) {
			count++
			sum += value
		})
	}
	fmt.Println("in ranges", count, sum)

	count, sum = 0, 0
	for range 10 {
		tree.each(func(_, value uint64) {
			count++
			sum = sum*31 + value
		})
	}
	fmt.Println("walked", count/10, sum)
}
