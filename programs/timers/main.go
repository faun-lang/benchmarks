// Timers: fire the earliest of many timers and set it again, over and over, putting off others as it goes.
package main

import (
	"cmp"
	"fmt"
	"os"
	"strconv"
)

const tasks = 50000

type timer struct{ time, task uint64 }

// compare orders timers by time, and then by task.
func (t timer) compare(other timer) int {
	return cmp.Or(cmp.Compare(t.time, other.time), cmp.Compare(t.task, other.task))
}

// Go has no sorted map, so the program has one of its own, an AVL tree, a nil
// pointer standing for an empty one.
type node struct {
	left, right *node
	timer       timer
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

func (t *node) insert(timer timer) *node {
	if t == nil {
		return &node{timer: timer, height: 1}
	}
	switch order := timer.compare(t.timer); {
	case order < 0:
		t.left = t.left.insert(timer)
	case order > 0:
		t.right = t.right.insert(timer)
	default:
		return t
	}
	return t.balance()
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

func (t *node) delete(timer timer) *node {
	if t == nil {
		return nil
	}
	switch order := timer.compare(t.timer); {
	case order < 0:
		t.left = t.left.delete(timer)
	case order > 0:
		t.right = t.right.delete(timer)
	case t.right == nil:
		return t.left
	default:
		first, rest := t.right.takeFirst()
		first.left, first.right = t.left, rest
		t = first
	}
	return t.balance()
}

func mix(i uint64) uint64 {
	z := i + 0x9e3779b97f4a7c15
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func main() {
	n, _ := strconv.ParseUint(os.Args[1], 10, 64)
	due := make([]uint64, tasks)
	var timers *node
	for task := range uint64(tasks) {
		due[task] = mix(task) % 1_000_000
		timers = timers.insert(timer{due[task], task})
	}

	var now, checksum uint64
	for j := range n {
		var first *node
		first, timers = timers.takeFirst()
		task := first.timer.task
		now = first.timer.time
		checksum = checksum*31 + task
		due[task] = now + mix(tasks+2*j)%1_000_000 + 1
		timers = timers.insert(timer{due[task], task})

		s := mix(tasks + 1 + 2*j)
		task = (s >> 32) % tasks
		timers = timers.delete(timer{due[task], task})
		due[task] = now + s%1_000_000 + 1
		timers = timers.insert(timer{due[task], task})
	}
	fmt.Println(now, checksum)
}
