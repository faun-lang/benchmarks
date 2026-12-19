// Rbtree: insert n keys into a red-black tree, then count the values that are true.
// A Go translation of Koka's test/fip/src/rbtree/rbtree-clrs.c (Apache-2.0), the tree
// of 'Introduction to Algorithms' changed in place, adapted to the driver of Koka's
// test/bench/koka/rbtree.kk: one tree of n keys, its size as an argument.
package main

import (
	"fmt"
	"os"
	"strconv"
)

type color int

const (
	red color = iota
	black
)

type node struct {
	key                 int32
	value               bool
	color               color
	left, right, parent *node
}

type tree struct {
	nil, root *node
}

func newTree() *tree {
	sentinel := &node{color: black}
	return &tree{nil: sentinel, root: sentinel}
}

func (t *tree) leftRotate(x *node) {
	y := x.right
	x.right = y.left
	if y.left != t.nil {
		y.left.parent = x
	}
	y.parent = x.parent
	if x.parent == t.nil {
		t.root = y
	} else if x == x.parent.left {
		x.parent.left = y
	} else {
		x.parent.right = y
	}
	y.left = x
	x.parent = y
}

func (t *tree) rightRotate(x *node) {
	y := x.left
	x.left = y.right
	if y.right != t.nil {
		y.right.parent = x
	}
	y.parent = x.parent
	if x.parent == t.nil {
		t.root = y
	} else if x == x.parent.right {
		x.parent.right = y
	} else {
		x.parent.left = y
	}
	y.right = x
	x.parent = y
}

func (t *tree) insertFixup(z *node) {
	for z.parent.color == red {
		if z.parent == z.parent.parent.left {
			y := z.parent.parent.right
			if y.color == red {
				z.parent.color = black
				y.color = black
				z.parent.parent.color = red
				z = z.parent.parent
			} else {
				if z == z.parent.right {
					z = z.parent
					t.leftRotate(z)
				}
				z.parent.color = black
				z.parent.parent.color = red
				t.rightRotate(z.parent.parent)
			}
		} else {
			y := z.parent.parent.left
			if y.color == red {
				z.parent.color = black
				y.color = black
				z.parent.parent.color = red
				z = z.parent.parent
			} else {
				if z == z.parent.left {
					z = z.parent
					t.rightRotate(z)
				}
				z.parent.color = black
				z.parent.parent.color = red
				t.leftRotate(z.parent.parent)
			}
		}
	}
	t.root.color = black
}

func (t *tree) insert(key int32, value bool) {
	z := &node{key: key, value: value}
	y := t.nil
	x := t.root
	for x != t.nil {
		y = x
		if z.key < x.key {
			x = x.left
		} else {
			x = x.right
		}
	}
	z.parent = y
	if y == t.nil {
		t.root = z
	} else if z.key < y.key {
		y.left = z
	} else {
		y.right = z
	}
	z.left = t.nil
	z.right = t.nil
	z.color = red
	t.insertFixup(z)
}

func (t *tree) countTrue(n *node) int32 {
	if n == t.nil {
		return 0
	}
	c := t.countTrue(n.left) + t.countTrue(n.right)
	if n.value {
		c++
	}
	return c
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: rbtree N")
		os.Exit(2)
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		os.Exit(2)
	}
	t := newTree()
	for i := int32(n) - 1; i >= 0; i-- {
		t.insert(i, i%10 == 0)
	}
	fmt.Println(t.countTrue(t.root))
}
