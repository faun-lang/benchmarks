// Deriv: differentiate x^x again and again, simplifying as it goes.
package main

import (
	"fmt"
	"os"
	"strconv"
)

type kind int

const (
	Num kind = iota
	X
	Add
	Mul
	Pow
	Ln
)

// Expressions share their parts.
type expr struct {
	kind        kind
	num         int
	left, right *expr
}

func num(n int) *expr { return &expr{kind: Num, num: n} }

func (e *expr) is(n int) bool { return e.kind == Num && e.num == n }

func add(f, g *expr) *expr {
	switch {
	case f.kind == Num && g.kind == Num:
		return num(f.num + g.num)
	case f.is(0):
		return g
	case g.is(0):
		return f
	case g.kind == Num:
		return add(g, f)
	case g.kind == Add && g.left.kind == Num && f.kind == Num:
		return add(num(f.num+g.left.num), g.right)
	case g.kind == Add && g.left.kind == Num:
		return add(g.left, add(f, g.right))
	case f.kind == Add:
		return add(f.left, add(f.right, g))
	}
	return &expr{kind: Add, left: f, right: g}
}

func mul(f, g *expr) *expr {
	switch {
	case f.kind == Num && g.kind == Num:
		return num(f.num * g.num)
	case f.is(0) || g.is(0):
		return num(0)
	case f.is(1):
		return g
	case g.is(1):
		return f
	case g.kind == Num:
		return mul(g, f)
	case g.kind == Mul && g.left.kind == Num && f.kind == Num:
		return mul(num(f.num*g.left.num), g.right)
	case g.kind == Mul && g.left.kind == Num:
		return mul(g.left, mul(f, g.right))
	case f.kind == Mul:
		return mul(f.left, mul(f.right, g))
	}
	return &expr{kind: Mul, left: f, right: g}
}

func pow(f, g *expr) *expr {
	switch {
	case g.is(0):
		return num(1)
	case g.is(1):
		return f
	}
	return &expr{kind: Pow, left: f, right: g}
}

func derivative(e *expr) *expr {
	f, g := e.left, e.right
	switch e.kind {
	case Num:
		return num(0)
	case X:
		return num(1)
	case Add:
		return add(derivative(f), derivative(g))
	case Mul:
		return add(mul(f, derivative(g)), mul(g, derivative(f)))
	case Pow:
		ln := &expr{kind: Ln, left: f}
		return mul(e, add(mul(mul(g, derivative(f)), pow(f, num(-1))), mul(ln, derivative(g))))
	default:
		return mul(derivative(f), pow(f, num(-1)))
	}
}

func leaves(e *expr) int {
	switch e.kind {
	case Num, X:
		return 1
	case Ln:
		return leaves(e.left)
	}
	return leaves(e.left) + leaves(e.right)
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	x := &expr{kind: X}
	e := pow(x, x)
	for i := 0; i < n; i++ {
		e = derivative(e)
		fmt.Println(leaves(e))
	}
}
