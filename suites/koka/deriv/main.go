// Deriv: differentiate x^x n times, simplifying as it goes, and count the leaves
// of each derivative.
// A Go translation of Koka's test/bench/cpp/deriv.cpp (Apache-2.0), changed to take
// the number of derivatives as an argument. Derivatives share their parts, and the
// collector frees what none holds.
package main

import (
	"fmt"
	"os"
	"strconv"
)

type kind int

const (
	val kind = iota
	vr
	add
	mul
	pow
	ln
)

type expr struct {
	kind        kind
	value       int64  // val
	name        string // vr
	left, right *expr  // add, mul, pow; ln has only left
}

func mkVal(i int64) *expr { return &expr{kind: val, value: i} }

func mkBin(k kind, l, r *expr) *expr { return &expr{kind: k, left: l, right: r} }

func isVal(e *expr, i int64) bool { return e.kind == val && e.value == i }

// x to the nth. A power of two numbers never arises here; a negative one
// would give 0.
func pown(x, n int64) int64 {
	if n < 0 {
		return 0
	}
	r := int64(1)
	for ; n > 0; n-- {
		r *= x
	}
	return r
}

func mkAdd(x, y *expr) *expr {
	switch {
	case x.kind == val && y.kind == val:
		return mkVal(x.value + y.value)
	case isVal(x, 0):
		return y
	case isVal(y, 0):
		return x
	case y.kind == val:
		return mkAdd(y, x)
	case x.kind == val && y.kind == add && y.left.kind == val:
		return mkAdd(mkVal(x.value+y.left.value), y.right)
	case y.kind == add && y.left.kind == val:
		return mkAdd(y.left, mkAdd(x, y.right))
	case x.kind == add:
		return mkAdd(x.left, mkAdd(x.right, y))
	}
	return mkBin(add, x, y)
}

func mkMul(x, y *expr) *expr {
	switch {
	case x.kind == val && y.kind == val:
		return mkVal(x.value * y.value)
	case isVal(x, 0), isVal(y, 0):
		return mkVal(0)
	case isVal(x, 1):
		return y
	case isVal(y, 1):
		return x
	case y.kind == val:
		return mkMul(y, x)
	case x.kind == val && y.kind == mul && y.left.kind == val:
		return mkMul(mkVal(x.value*y.left.value), y.right)
	case y.kind == mul && y.left.kind == val:
		return mkMul(y.left, mkMul(x, y.right))
	case x.kind == mul:
		return mkMul(x.left, mkMul(x.right, y))
	}
	return mkBin(mul, x, y)
}

func mkPow(x, y *expr) *expr {
	switch {
	case x.kind == val && y.kind == val:
		return mkVal(pown(x.value, y.value))
	case isVal(y, 0):
		return mkVal(1)
	case isVal(y, 1):
		return x
	case isVal(x, 0):
		return mkVal(0)
	}
	return mkBin(pow, x, y)
}

func mkLn(n *expr) *expr {
	if isVal(n, 1) {
		return mkVal(0)
	}
	return mkBin(ln, n, nil)
}

func d(x string, e *expr) *expr {
	f, g := e.left, e.right
	switch e.kind {
	case val:
		return mkVal(0)
	case vr:
		if e.name == x {
			return mkVal(1)
		}
		return mkVal(0)
	case add:
		return mkAdd(d(x, f), d(x, g))
	case mul:
		return mkAdd(mkMul(f, d(x, g)), mkMul(g, d(x, f)))
	case pow:
		return mkMul(mkPow(f, g), mkAdd(mkMul(mkMul(g, d(x, f)), mkPow(f, mkVal(-1))), mkMul(mkLn(f), d(x, g))))
	default:
		return mkMul(d(x, f), mkPow(f, mkVal(-1)))
	}
}

func count(e *expr) int64 {
	switch e.kind {
	case val, vr:
		return 1
	case ln:
		return count(e.left)
	}
	return count(e.left) + count(e.right)
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: deriv N")
		os.Exit(2)
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		os.Exit(2)
	}
	x := &expr{kind: vr, name: "x"}
	e := mkPow(x, x)
	for i := 0; i < n; i++ {
		e = d("x", e)
		fmt.Printf("%d count: %d\n", i+1, count(e))
	}
	fmt.Println("done")
}
