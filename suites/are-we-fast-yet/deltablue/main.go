// DeltaBlue: an incremental constraint solver, on a chain of N variables and on
// N scaled pairs of variables.
// A Go translation of Are We Fast Yet's benchmarks/C++/src/deltablue.h and
// deltablue.cpp (Mario Wolczko's terms, see AWFY's LICENSE.md), changed to take
// its size as an argument and to print the marks each test used. A strength is
// its number, without the dictionaries that look it up by name, and each kind
// of constraint is a type behind one interface.
package main

import (
	"fmt"
	"os"
	"strconv"
)

// Strengths, strongest first: a smaller number is stronger.
const (
	required        = -800
	preferred       = -400
	strongDefault   = -200
	defaultStrength = 0
	absoluteWeakest = 10000
)

func stronger(s, t int) bool { return s < t }
func weaker(s, t int) bool   { return s > t }

func weakest(s, t int) int {
	if weaker(t, s) {
		return t
	}
	return s
}

type Direction int

const (
	forward Direction = iota
	backward
	none
)

type Variable struct {
	value        int
	constraints  []Constraint
	determinedBy Constraint
	mark         int
	walkStrength int
	stay         bool
}

func newVariable(value int) *Variable {
	return &Variable{value: value, constraints: make([]Constraint, 0, 2), walkStrength: absoluteWeakest, stay: true}
}

func (v *Variable) removeConstraint(c Constraint) {
	kept := v.constraints[:0]
	for _, d := range v.constraints {
		if d != c {
			kept = append(kept, d)
		}
	}
	v.constraints = kept
	if v.determinedBy == c {
		v.determinedBy = nil
	}
}

type Constraint interface {
	strength() int
	isInput() bool
	isSatisfied() bool
	addToGraph()
	removeFromGraph()
	chooseMethod(mark int)
	execute()
	inputsDo(fn func(*Variable))
	inputsHasOne(fn func(*Variable) bool) bool
	markUnsatisfied()
	output() *Variable
	recalculate()
}

// An edit or a stay constraint, on one variable.
type Unary struct {
	str       int
	out       *Variable
	satisfied bool
	input     bool
}

func (c *Unary) strength() int     { return c.str }
func (c *Unary) isInput() bool     { return c.input }
func (c *Unary) isSatisfied() bool { return c.satisfied }

func (c *Unary) addToGraph() {
	c.out.constraints = append(c.out.constraints, c)
	c.satisfied = false
}

func (c *Unary) removeFromGraph() {
	c.out.removeConstraint(c)
	c.satisfied = false
}

func (c *Unary) chooseMethod(mark int) {
	c.satisfied = c.out.mark != mark && stronger(c.str, c.out.walkStrength)
}

// Edit and stay constraints do nothing.
func (c *Unary) execute()                               {}
func (c *Unary) inputsDo(func(*Variable))               {}
func (c *Unary) inputsHasOne(func(*Variable) bool) bool { return false }
func (c *Unary) markUnsatisfied()                       { c.satisfied = false }
func (c *Unary) output() *Variable                      { return c.out }

func (c *Unary) recalculate() {
	c.out.walkStrength = c.str
	c.out.stay = !c.isInput()
	if c.out.stay {
		c.execute()
	}
}

// An equality constraint, and the part of a scale constraint they share.
type Binary struct {
	str       int
	v1        *Variable
	v2        *Variable
	direction Direction
}

func (c *Binary) strength() int     { return c.str }
func (c *Binary) isInput() bool     { return false }
func (c *Binary) isSatisfied() bool { return c.direction != none }

func (c *Binary) addToGraph() {
	c.v1.constraints = append(c.v1.constraints, c)
	c.v2.constraints = append(c.v2.constraints, c)
	c.direction = none
}

func (c *Binary) removeFromGraph() {
	c.v1.removeConstraint(c)
	c.v2.removeConstraint(c)
	c.direction = none
}

func (c *Binary) chooseMethod(mark int) {
	switch {
	case c.v1.mark == mark:
		if c.v2.mark != mark && stronger(c.str, c.v2.walkStrength) {
			c.direction = forward
		} else {
			c.direction = none
		}
	case c.v2.mark == mark:
		if c.v1.mark != mark && stronger(c.str, c.v1.walkStrength) {
			c.direction = backward
		} else {
			c.direction = none
		}
	case weaker(c.v1.walkStrength, c.v2.walkStrength):
		if stronger(c.str, c.v1.walkStrength) {
			c.direction = backward
		} else {
			c.direction = none
		}
	case stronger(c.str, c.v2.walkStrength):
		c.direction = forward
	default:
		c.direction = none
	}
}

func (c *Binary) execute() {
	if c.direction == forward {
		c.v2.value = c.v1.value
	} else {
		c.v1.value = c.v2.value
	}
}

func (c *Binary) inputsDo(fn func(*Variable)) {
	if c.direction == forward {
		fn(c.v1)
	} else {
		fn(c.v2)
	}
}

func (c *Binary) inputsHasOne(fn func(*Variable) bool) bool {
	if c.direction == forward {
		return fn(c.v1)
	}
	return fn(c.v2)
}

func (c *Binary) markUnsatisfied() { c.direction = none }

func (c *Binary) output() *Variable {
	if c.direction == forward {
		return c.v2
	}
	return c.v1
}

func (c *Binary) ends() (in, out *Variable) {
	if c.direction == forward {
		return c.v1, c.v2
	}
	return c.v2, c.v1
}

func (c *Binary) recalculate() {
	in, out := c.ends()
	out.walkStrength = weakest(c.str, in.walkStrength)
	out.stay = in.stay
	if out.stay {
		c.execute()
	}
}

// A scale constraint: dest = src * scale + offset. It asks whether its
// inputs are known as a binary constraint does, of its end alone.
type Scale struct {
	Binary
	scale  *Variable
	offset *Variable
}

func (c *Scale) addToGraph() {
	c.v1.constraints = append(c.v1.constraints, c)
	c.v2.constraints = append(c.v2.constraints, c)
	c.scale.constraints = append(c.scale.constraints, c)
	c.offset.constraints = append(c.offset.constraints, c)
	c.direction = none
}

func (c *Scale) removeFromGraph() {
	c.v1.removeConstraint(c)
	c.v2.removeConstraint(c)
	c.scale.removeConstraint(c)
	c.offset.removeConstraint(c)
	c.direction = none
}

func (c *Scale) execute() {
	if c.direction == forward {
		c.v2.value = c.v1.value*c.scale.value + c.offset.value
	} else {
		c.v1.value = (c.v2.value - c.offset.value) / c.scale.value
	}
}

func (c *Scale) inputsDo(fn func(*Variable)) {
	if c.direction == forward {
		fn(c.v1)
	} else {
		fn(c.v2)
	}
	fn(c.scale)
	fn(c.offset)
}

func (c *Scale) recalculate() {
	in, out := c.ends()
	out.walkStrength = weakest(c.str, in.walkStrength)
	out.stay = in.stay && c.scale.stay && c.offset.stay
	if out.stay {
		c.execute()
	}
}

type Planner struct {
	currentMark int
}

func (p *Planner) newMark() int {
	p.currentMark++
	return p.currentMark
}

func (p *Planner) addConstraint(c Constraint) {
	c.addToGraph()
	p.incrementalAdd(c)
}

func (p *Planner) edit(v *Variable, strength int) Constraint {
	c := &Unary{str: strength, out: v, input: true}
	p.addConstraint(c)
	return c
}

func (p *Planner) stay(v *Variable, strength int) {
	p.addConstraint(&Unary{str: strength, out: v})
}

func (p *Planner) equality(v1, v2 *Variable, strength int) {
	p.addConstraint(&Binary{str: strength, v1: v1, v2: v2, direction: none})
}

func (p *Planner) scale(src, scale, offset, dest *Variable, strength int) {
	p.addConstraint(&Scale{Binary{strength, src, dest, none}, scale, offset})
}

func (p *Planner) destroyConstraint(c Constraint) {
	if c.isSatisfied() {
		p.incrementalRemove(c)
	}
	c.removeFromGraph()
}

func inputsKnown(c Constraint, mark int) bool {
	return !c.inputsHasOne(func(v *Variable) bool {
		return !(v.mark == mark || v.stay || v.determinedBy == nil)
	})
}

func (p *Planner) satisfy(c Constraint, mark int) Constraint {
	var overridden Constraint
	c.chooseMethod(mark)
	if c.isSatisfied() {
		c.inputsDo(func(in *Variable) { in.mark = mark })
		out := c.output()
		overridden = out.determinedBy
		if overridden != nil {
			overridden.markUnsatisfied()
		}
		out.determinedBy = c
		if !p.addPropagate(c, mark) {
			panic("Cycle encountered")
		}
		out.mark = mark
	} else if c.strength() == required {
		panic("Could not satisfy a required constraint")
	}
	return overridden
}

func (p *Planner) incrementalAdd(c Constraint) {
	mark := p.newMark()
	overridden := p.satisfy(c, mark)
	for overridden != nil {
		overridden = p.satisfy(overridden, mark)
	}
}

func (p *Planner) incrementalRemove(c Constraint) {
	out := c.output()
	c.markUnsatisfied()
	c.removeFromGraph()
	for _, u := range p.removePropagateFrom(out) {
		p.incrementalAdd(u)
	}
}

func constraintsConsuming(v *Variable, fn func(Constraint)) {
	determining := v.determinedBy
	for _, c := range v.constraints {
		if c != determining && c.isSatisfied() {
			fn(c)
		}
	}
}

func (p *Planner) addPropagate(c Constraint, mark int) bool {
	todo := []Constraint{c}
	for len(todo) > 0 {
		d := todo[0]
		todo = todo[1:]
		if d.output().mark == mark {
			p.incrementalRemove(c)
			return false
		}
		d.recalculate()
		constraintsConsuming(d.output(), func(c Constraint) { todo = append(todo, c) })
	}
	return true
}

// AWFY's own sort, a quicksort on the median of three.
func sortRange[T any](v []T, i, j int, c func(T, T) int) {
	n := j + 1 - i
	if n <= 1 {
		return
	}
	di, dj := v[i], v[j]
	if c(di, dj) > 0 {
		v[i], v[j] = v[j], v[i]
		di, dj = dj, di
	}
	if n > 2 {
		ij := (i + j) / 2
		dij := v[ij]
		if c(di, dij) <= 0 {
			if c(dij, dj) > 0 {
				v[j], v[ij] = v[ij], v[j]
				dij = dj
			}
		} else {
			v[i], v[ij] = v[ij], v[i]
			dij = di
		}
		if n > 3 {
			k, l := i, j-1
			for {
				for k <= l && c(dij, v[l]) <= 0 {
					l--
				}
				k++
				for k <= l && c(v[k], dij) <= 0 {
					k++
				}
				if k > l {
					break
				}
				v[k], v[l] = v[l], v[k]
			}
			sortRange(v, i, l, c)
			sortRange(v, k, j, c)
		}
	}
}

func (p *Planner) removePropagateFrom(out *Variable) []Constraint {
	var unsatisfied []Constraint
	out.determinedBy = nil
	out.walkStrength = absoluteWeakest
	out.stay = true
	todo := []*Variable{out}
	for len(todo) > 0 {
		v := todo[0]
		todo = todo[1:]
		for _, c := range v.constraints {
			if !c.isSatisfied() {
				unsatisfied = append(unsatisfied, c)
			}
		}
		constraintsConsuming(v, func(c Constraint) {
			c.recalculate()
			todo = append(todo, c.output())
		})
	}
	if len(unsatisfied) > 0 {
		sortRange(unsatisfied, 0, len(unsatisfied)-1, func(c1, c2 Constraint) int {
			if stronger(c1.strength(), c2.strength()) {
				return -1
			}
			return 1
		})
	}
	return unsatisfied
}

func (p *Planner) makePlan(sources []Constraint) []Constraint {
	mark := p.newMark()
	plan := make([]Constraint, 0, 15)
	todo := sources
	for len(todo) > 0 {
		c := todo[0]
		todo = todo[1:]
		if c.output().mark != mark && inputsKnown(c, mark) {
			plan = append(plan, c)
			c.output().mark = mark
			constraintsConsuming(c.output(), func(c Constraint) { todo = append(todo, c) })
		}
	}
	return plan
}

func (p *Planner) extractPlanFromConstraints(constraints []Constraint) []Constraint {
	var sources []Constraint
	for _, c := range constraints {
		if c.isInput() && c.isSatisfied() {
			sources = append(sources, c)
		}
	}
	return p.makePlan(sources)
}

func executePlan(plan []Constraint) {
	for _, c := range plan {
		c.execute()
	}
}

func (p *Planner) change(v *Variable, newValue int) {
	edit := p.edit(v, preferred)
	plan := p.extractPlanFromConstraints([]Constraint{edit})
	for i := 0; i < 10; i++ {
		v.value = newValue
		executePlan(plan)
	}
	p.destroyConstraint(edit)
}

// Returns the marks the planner used.
func chainTest(n int) int {
	planner := &Planner{currentMark: 1}
	vars := make([]*Variable, n+1)
	for i := range vars {
		vars[i] = newVariable(0)
	}
	for i := 0; i < n; i++ {
		planner.equality(vars[i], vars[i+1], required)
	}
	planner.stay(vars[n], strongDefault)

	edit := planner.edit(vars[0], preferred)
	plan := planner.extractPlanFromConstraints([]Constraint{edit})
	for i := 0; i < 100; i++ {
		vars[0].value = i
		executePlan(plan)
		if vars[n].value != i {
			panic("Chain test failed!")
		}
	}
	planner.destroyConstraint(edit)
	return planner.currentMark
}

func projectionTest(n int) int {
	planner := &Planner{currentMark: 1}
	var dests []*Variable
	scale := newVariable(10)
	offset := newVariable(1000)
	var src, dst *Variable
	for i := 1; i <= n; i++ {
		src = newVariable(i)
		dst = newVariable(i)
		dests = append(dests, dst)
		planner.stay(src, defaultStrength)
		planner.scale(src, scale, offset, dst, required)
	}

	planner.change(src, 17)
	if dst.value != 1170 {
		panic("Projection test 1 failed!")
	}

	planner.change(dst, 1050)
	if src.value != 5 {
		panic("Projection test 2 failed!")
	}

	planner.change(scale, 5)
	for i := 0; i < n-1; i++ {
		if dests[i].value != (i+1)*5+1000 {
			panic("Projection test 3 failed!")
		}
	}

	planner.change(offset, 2000)
	for i := 0; i < n-1; i++ {
		if dests[i].value != (i+1)*5+2000 {
			panic("Projection test 4 failed!")
		}
	}
	return planner.currentMark
}

func main() {
	n := 0
	if len(os.Args) > 1 {
		n, _ = strconv.Atoi(os.Args[1])
	}
	if n <= 0 {
		fmt.Fprintln(os.Stderr, "usage: deltablue SIZE")
		os.Exit(2)
	}
	chain := chainTest(n)
	projection := projectionTest(n)
	fmt.Println("verified")
	fmt.Printf("chain test marks: %d\n", chain)
	fmt.Printf("projection test marks: %d\n", projection)
}
