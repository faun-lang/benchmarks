// The expression problem: three kinds of expression, three operations on them.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
)

type Expr interface {
	Count() int
	Evaluate() uint64
	Simplify() Expr
}

type Number uint64

func (n Number) Count() int       { return 1 }
func (n Number) Evaluate() uint64 { return uint64(n) }
func (n Number) Simplify() Expr   { return n }

type Add struct{ a, b Expr }

func (e *Add) Count() int       { return 1 + e.a.Count() + e.b.Count() }
func (e *Add) Evaluate() uint64 { return e.a.Evaluate() + e.b.Evaluate() }
func (e *Add) Simplify() Expr {
	a, b := e.a.Simplify(), e.b.Simplify()
	switch {
	case a == Number(0):
		return b
	case b == Number(0):
		return a
	}
	return &Add{a, b}
}

type Multiply struct{ a, b Expr }

func (e *Multiply) Count() int       { return 1 + e.a.Count() + e.b.Count() }
func (e *Multiply) Evaluate() uint64 { return e.a.Evaluate() * e.b.Evaluate() }
func (e *Multiply) Simplify() Expr {
	a, b := e.a.Simplify(), e.b.Simplify()
	switch {
	case a == Number(0) || b == Number(0):
		return Number(0)
	case a == Number(1):
		return b
	case b == Number(1):
		return a
	}
	return &Multiply{a, b}
}

// build makes an expression depth deep, its shape and numbers picked by seed.
func build(depth int, seed uint64) Expr {
	if depth == 0 {
		return Number((seed >> 33) % 4)
	}
	left := build(depth-1, next(seed))
	right := build(depth-1, next(seed+1))
	if (seed>>40)%2 == 0 {
		return &Add{left, right}
	}
	return &Multiply{left, right}
}

func next(seed uint64) uint64 {
	return seed*6364136223846793005 + 1442695040888963407
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: expression-problem DEPTH")
	}
	depth, err := strconv.Atoi(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	expr := build(depth, 1)
	simple := expr.Simplify()
	fmt.Println(expr.Count(), "parts make", expr.Evaluate())
	fmt.Println(simple.Count(), "parts make", simple.Evaluate())
}
