// Cfold: n times, build a sum of 2^16 leaves, reassociate it to the right and fold
// its constants, and add up its value before and after.
// A Go translation of Koka's test/bench/cpp/cfold.cpp (Apache-2.0), changed to do
// the work of Koka's koka/cfold.kk `test`: n times at depth 16, n given as an
// argument. Round i starts the leaves' numbers from i where upstream starts from
// 1, and the two values are summed over the rounds and printed on lines of their
// own. Constants are folded all the way down as in the Koka, where the C++ folds
// only at the root. Trees share their parts, and the collector frees them.
package main

import (
	"fmt"
	"os"
	"strconv"
)

type kind int

const (
	vr kind = iota
	val
	add
	mul
)

type expr struct {
	kind        kind
	value       int64 // vr, val
	left, right *expr // add, mul
}

func leaf(k kind, v int64) *expr { return &expr{kind: k, value: v} }

func bin(k kind, l, r *expr) *expr { return &expr{kind: k, left: l, right: r} }

func mkExpr(n, v int64) *expr {
	if n == 0 {
		if v == 0 {
			return leaf(vr, 1)
		}
		return leaf(val, v)
	}
	return bin(add, mkExpr(n-1, v+1), mkExpr(n-1, max(v-1, 0)))
}

// e1 with e2 at the end of its spine of k.
func appendTo(k kind, e1, e2 *expr) *expr {
	if e1.kind == k {
		return bin(k, e1.left, appendTo(k, e1.right, e2))
	}
	return bin(k, e1, e2)
}

func reassoc(e *expr) *expr {
	if e.kind == add || e.kind == mul {
		return appendTo(e.kind, reassoc(e.left), reassoc(e.right))
	}
	return e
}

func apply(k kind, a, b int64) int64 {
	if k == add {
		return a + b
	}
	return a * b
}

func cfold(e *expr) *expr {
	if e.kind != add && e.kind != mul {
		return e
	}
	k := e.kind
	e1, e2 := cfold(e.left), cfold(e.right)
	if e1.kind == val {
		a := e1.value
		switch {
		case e2.kind == val:
			return leaf(val, apply(k, a, e2.value))
		case e2.kind == k && e2.right.kind == val:
			return bin(k, leaf(val, apply(k, a, e2.right.value)), e2.left)
		case e2.kind == k && e2.left.kind == val:
			return bin(k, leaf(val, apply(k, a, e2.left.value)), e2.right)
		}
	}
	return bin(k, e1, e2)
}

func eval(e *expr) int64 {
	switch e.kind {
	case val:
		return e.value
	case add:
		return eval(e.left) + eval(e.right)
	case mul:
		return eval(e.left) * eval(e.right)
	}
	return 0
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: cfold N")
		os.Exit(2)
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		os.Exit(2)
	}
	var v1, v2 int64
	for i := 1; i <= n; i++ {
		e := mkExpr(16, int64(i))
		v1 += eval(e)
		v2 += eval(cfold(reassoc(e)))
	}
	fmt.Println(v1)
	fmt.Println(v2)
}
