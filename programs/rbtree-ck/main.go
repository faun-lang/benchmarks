// Rbtree-ck: insert n keys into a persistent red-black tree, keeping every fifth
// version, then count the values that are true in the last.
// A Go translation of Koka's test/bench/koka/rbtree-ck.kk (Apache-2.0), changed to
// take its size as an argument. Versions share their nodes; the collector frees
// what no kept version holds.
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

// A tree is a *node, nil being the empty tree.
type node struct {
	color color
	left  *node
	key   int
	value bool
	right *node
}

func mk(c color, l *node, k int, v bool, r *node) *node {
	return &node{c, l, k, v, r}
}

func fold[A any](t *node, acc A, f func(int, bool, A) A) A {
	if t == nil {
		return acc
	}
	return fold(t.right, f(t.key, t.value, fold(t.left, acc, f)), f)
}

func isRed(t *node) bool {
	return t != nil && t.color == red
}

func balance1(kv int, vv bool, t *node, s *node) *node {
	switch {
	case s == nil:
		return nil
	case isRed(s.left):
		l := s.left
		return mk(red, mk(black, l.left, l.key, l.value, l.right), s.key, s.value, mk(black, s.right, kv, vv, t))
	case isRed(s.right):
		r := s.right
		return mk(red, mk(black, s.left, s.key, s.value, r.left), r.key, r.value, mk(black, r.right, kv, vv, t))
	default:
		return mk(black, mk(red, s.left, s.key, s.value, s.right), kv, vv, t)
	}
}

func balance2(t *node, kv int, vv bool, s *node) *node {
	switch {
	case s == nil:
		return nil
	case isRed(s.left):
		l := s.left
		return mk(red, mk(black, t, kv, vv, l.left), l.key, l.value, mk(black, l.right, s.key, s.value, s.right))
	case isRed(s.right):
		r := s.right
		return mk(red, mk(black, t, kv, vv, s.left), s.key, s.value, mk(black, r.left, r.key, r.value, r.right))
	default:
		return mk(black, t, kv, vv, mk(red, s.left, s.key, s.value, s.right))
	}
}

func ins(t *node, kx int, vx bool) *node {
	if t == nil {
		return mk(red, nil, kx, vx, nil)
	}
	l, ky, vy, r := t.left, t.key, t.value, t.right
	if t.color == red {
		if kx < ky {
			return mk(red, ins(l, kx, vx), ky, vy, r)
		} else if kx == ky {
			return mk(red, l, kx, vx, r)
		}
		return mk(red, l, ky, vy, ins(r, kx, vx))
	}
	if kx < ky {
		if isRed(l) {
			return balance1(ky, vy, r, ins(l, kx, vx))
		}
		return mk(black, ins(l, kx, vx), ky, vy, r)
	} else if kx == ky {
		return mk(black, l, kx, vx, r)
	} else if isRed(r) {
		return balance2(l, ky, vy, ins(r, kx, vx))
	}
	return mk(black, l, ky, vy, ins(r, kx, vx))
}

func setBlack(t *node) *node {
	if t == nil {
		return nil
	}
	return mk(black, t.left, t.key, t.value, t.right)
}

func insert(t *node, k int, v bool) *node {
	if isRed(t) {
		return setBlack(ins(t, k, v))
	}
	return ins(t, k, v)
}

func makeTrees(freq, n int) []*node {
	var t *node
	var acc []*node
	for ; n > 0; n-- {
		t = insert(t, n, n%10 == 0)
		if n%freq == 0 {
			acc = append(acc, t)
		}
	}
	return append(acc, t)
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: rbtree-ck N")
		os.Exit(2)
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		os.Exit(2)
	}
	trees := makeTrees(5, n)
	last := trees[len(trees)-1]
	fmt.Println(fold(last, 0, func(_ int, v bool, r int) int {
		if v {
			return r + 1
		}
		return r
	}))
}
