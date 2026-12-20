// DeltaBlue: solve constraints incrementally, on a chain of equalities and on scaled pairs.
package main

import (
	"fmt"
	"os"
	"slices"
	"strconv"
)

// Strengths, strongest first: a smaller number is stronger.
const (
	required      = -800
	preferred     = -400
	strongDefault = -200
	normal        = 0
	weakest       = 10000
)

type Kind int

const (
	edit Kind = iota
	stay
	equality
	scale
)

type Direction int

const (
	none Direction = iota
	forward
	backward
)

type Variable struct {
	value        int
	constraints  []*Constraint
	determinedBy *Constraint
	mark         int
	walkStrength int
	stay         bool
}

// A Constraint runs forward from from to to, backward, or not at all. An edit
// or a stay constraint has only to. A scale constraint keeps
// to = from * scale + offset.
type Constraint struct {
	kind                    Kind
	strength                int
	direction               Direction
	from, to, scale, offset *Variable
}

func (c *Constraint) input() *Variable {
	if c.direction == forward {
		return c.from
	}
	return c.to
}

func (c *Constraint) output() *Variable {
	if c.direction == backward {
		return c.from
	}
	return c.to
}

func (c *Constraint) ends() []*Variable {
	switch c.kind {
	case edit, stay:
		return []*Variable{c.to}
	case equality:
		return []*Variable{c.from, c.to}
	}
	return []*Variable{c.from, c.to, c.scale, c.offset}
}

func (c *Constraint) detach() {
	for _, v := range c.ends() {
		v.constraints = slices.DeleteFunc(v.constraints, func(d *Constraint) bool { return d == c })
		if v.determinedBy == c {
			v.determinedBy = nil
		}
	}
	c.direction = none
}

// choose runs a constraint towards the end that is not marked, or else the
// weaker end, if the constraint is stronger than that end.
func (c *Constraint) choose(mark int) Direction {
	isForward := c.from == nil || c.from.mark == mark ||
		(c.to.mark != mark && c.from.walkStrength <= c.to.walkStrength)
	out, direction := c.to, forward
	if !isForward {
		out, direction = c.from, backward
	}
	if out.mark == mark || c.strength >= out.walkStrength {
		return none
	}
	return direction
}

func (c *Constraint) execute() {
	switch {
	case c.kind == equality && c.direction == forward:
		c.to.value = c.from.value
	case c.kind == equality:
		c.from.value = c.to.value
	case c.kind == scale && c.direction == forward:
		c.to.value = c.from.value*c.scale.value + c.offset.value
	case c.kind == scale:
		c.from.value = (c.to.value - c.offset.value) / c.scale.value
	}
}

// recalculate gives the output the strength and stay its inputs give it, and
// works it out where it stays.
func (c *Constraint) recalculate() {
	out := c.output()
	if c.kind == edit || c.kind == stay {
		out.walkStrength = c.strength
		out.stay = c.kind == stay
		return
	}
	in := c.input()
	out.walkStrength = max(in.walkStrength, c.strength)
	out.stay = in.stay && (c.kind != scale || c.scale.stay && c.offset.stay)
	if out.stay {
		c.execute()
	}
}

func (c *Constraint) markInputs(mark int) {
	if c.from != nil {
		c.input().mark = mark
	}
	if c.kind == scale {
		c.scale.mark = mark
		c.offset.mark = mark
	}
}

// consumers appends the satisfied constraints on v, but for the one that
// determines it.
func consumers(todo []*Constraint, v *Variable) []*Constraint {
	for _, c := range v.constraints {
		if c != v.determinedBy && c.direction != none {
			todo = append(todo, c)
		}
	}
	return todo
}

func pop(todo []*Constraint) (*Constraint, []*Constraint) {
	return todo[len(todo)-1], todo[:len(todo)-1]
}

// propagate works out the strengths downstream of c, which was just satisfied.
func propagate(c *Constraint, mark int) {
	todo := []*Constraint{c}
	for len(todo) > 0 {
		var d *Constraint
		d, todo = pop(todo)
		if d.output().mark == mark {
			panic("a cycle of constraints")
		}
		d.recalculate()
		todo = consumers(todo, d.output())
	}
}

var marks int

func newMark() int {
	marks++
	return marks
}

// satisfy satisfies c if it can, and returns the constraint it overrode.
func satisfy(c *Constraint, mark int) *Constraint {
	c.direction = c.choose(mark)
	if c.direction == none {
		if c.strength == required {
			panic("a required constraint left unsatisfied")
		}
		return nil
	}
	c.markInputs(mark)
	out := c.output()
	overridden := out.determinedBy
	if overridden != nil {
		overridden.direction = none
	}
	out.determinedBy = c
	propagate(c, mark)
	out.mark = mark
	return overridden
}

func add(c *Constraint) {
	mark := newMark()
	overridden := satisfy(c, mark)
	for overridden != nil {
		overridden = satisfy(overridden, mark)
	}
}

// remove takes c away, works out the strengths downstream of its output
// again, and adds back what that left unsatisfied, strongest first.
func remove(c *Constraint) {
	v := c.output()
	c.detach()
	v.determinedBy, v.walkStrength, v.stay = nil, weakest, true
	var todo, unsatisfied []*Constraint
	for {
		for _, d := range v.constraints {
			if d.direction == none {
				unsatisfied = append(unsatisfied, d)
			} else if d != v.determinedBy {
				d.recalculate()
				todo = append(todo, d)
			}
		}
		if len(todo) == 0 {
			break
		}
		var d *Constraint
		d, todo = pop(todo)
		v = d.output()
	}
	slices.SortStableFunc(unsatisfied, func(a, b *Constraint) int { return a.strength - b.strength })
	for _, d := range unsatisfied {
		add(d)
	}
}

func constrain(c *Constraint) *Constraint {
	for _, v := range c.ends() {
		v.constraints = append(v.constraints, c)
	}
	add(c)
	return c
}

func destroy(c *Constraint) {
	if c.direction != none {
		remove(c)
	} else {
		c.detach()
	}
}

// makePlan returns the constraints to run, in order, when the variable an edit
// constraint holds changes.
func makePlan(edit *Constraint) []*Constraint {
	mark := newMark()
	var plan []*Constraint
	todo := []*Constraint{edit}
	for len(todo) > 0 {
		var c *Constraint
		c, todo = pop(todo)
		out, in := c.output(), c.input()
		known := c.from == nil || in.mark == mark || in.stay || in.determinedBy == nil
		if out.mark != mark && known {
			plan = append(plan, c)
			out.mark = mark
			todo = consumers(todo, out)
		}
	}
	return plan
}

func run(plan []*Constraint) {
	for _, c := range plan {
		c.execute()
	}
}

// change sets v to value ten times through an edit constraint, and lets it go.
func change(v *Variable, value int) {
	c := constrain(&Constraint{kind: edit, strength: preferred, to: v})
	plan := makePlan(c)
	for range 10 {
		v.value = value
		run(plan)
	}
	destroy(c)
}

func variables(count int) []*Variable {
	v := make([]*Variable, count)
	for i := range v {
		v[i] = &Variable{walkStrength: weakest, stay: true}
	}
	return v
}

// chain edits the start of a chain of n equalities, held at its end, 100 times.
func chain(n int) {
	marks = 1
	v := variables(n + 1)
	for i := range n {
		constrain(&Constraint{kind: equality, strength: required, from: v[i], to: v[i+1]})
	}
	constrain(&Constraint{kind: stay, strength: strongDefault, to: v[n]})
	c := constrain(&Constraint{kind: edit, strength: preferred, to: v[0]})
	plan := makePlan(c)
	for i := range 100 {
		v[0].value = i
		run(plan)
	}
	destroy(c)
	fmt.Printf("chain: %d marks, end value %d\n", marks, v[n].value)
}

// projection makes n pairs, each the other scaled by a shared scale and
// offset, which change. Variable 0 is the scale, 1 the offset, and pair i is
// 2 + 2i and 3 + 2i.
func projection(n int) {
	marks = 1
	v := variables(2 + 2*n)
	v[0].value, v[1].value = 10, 1000
	for i := range n {
		from, to := v[2+2*i], v[3+2*i]
		from.value, to.value = i+1, i+1
		constrain(&Constraint{kind: stay, strength: normal, to: from})
		constrain(&Constraint{kind: scale, strength: required, from: from, to: to, scale: v[0], offset: v[1]})
	}
	sum := func() int {
		total := 0
		for i := range n {
			total += v[3+2*i].value
		}
		return total
	}
	from, to := v[2*n], v[2*n+1]
	change(from, 17)
	first := to.value
	change(to, 1050)
	second := from.value
	change(v[0], 5)
	third := sum()
	change(v[1], 2000)
	fmt.Printf("projection: %d marks, values %d %d %d %d\n", marks, first, second, third, sum())
}

func main() {
	n := 100
	if len(os.Args) > 1 {
		n, _ = strconv.Atoi(os.Args[1])
	}
	chain(n)
	projection(n)
}
