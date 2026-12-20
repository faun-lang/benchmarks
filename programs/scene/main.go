// Scene: move nodes of a tree that turn and shift what is under them, placing every node anew each frame.
package main

import (
	"fmt"
	"math"
	"os"
	"strconv"
)

// A product added to another value is rounded with float64(…), which keeps
// Go from fusing the two into one instruction, as no other language does.

const (
	frames = 100
	moves  = 100
)

// transform is a turn by the angle whose cosine and sine are c and s, then a
// shift by x and y.
type transform struct{ c, s, x, y float64 }

func newTransform(r uint64) transform {
	a := float64(r%64) - 31.5
	b := float64((r>>8)%64) - 31.5
	length := math.Sqrt(float64(a*a) + float64(b*b))
	return transform{a / length, b / length, float64((r>>16)%64) - 32, float64((r>>24)%64) - 32}
}

// then is local carried out, and then t.
func (t transform) then(local transform) transform {
	return transform{
		float64(t.c*local.c) - float64(t.s*local.s),
		float64(t.s*local.c) + float64(t.c*local.s),
		float64(t.c*local.x) - float64(t.s*local.y) + t.x,
		float64(t.s*local.x) + float64(t.c*local.y) + t.y,
	}
}

var state uint64 = 42

// next is SplitMix64.
func next() uint64 {
	state += 0x9e3779b97f4a7c15
	z := state
	z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9
	z = (z ^ (z >> 27)) * 0x94d049bb133111eb
	return z ^ (z >> 31)
}

type node struct {
	local, world transform
	children     []*node
}

var nodes int

func build(depth int) *node {
	r := next()
	n := &node{local: newTransform(r)}
	nodes++
	if depth > 0 {
		n.children = make([]*node, 1+(r>>32)%4)
		for i := range n.children {
			n.children[i] = build(depth - 1)
		}
	}
	return n
}

// place places the node and those under it, returning the sum of the whole
// parts of each one's x + y.
func (n *node) place(parent transform) int64 {
	n.world = parent.then(n.local)
	sum := int64(n.world.x + n.world.y)
	for _, child := range n.children {
		sum += child.place(n.world)
	}
	return sum
}

func main() {
	depth, _ := strconv.Atoi(os.Args[1])
	root := build(depth)
	var total int64
	for range frames {
		for range moves {
			n := root
			for steps := next() % uint64(depth+1); steps > 0 && len(n.children) > 0; steps-- {
				n = n.children[next()%uint64(len(n.children))]
			}
			n.local = newTransform(next())
		}
		total += root.place(transform{c: 1})
	}
	fmt.Println(nodes, total)
}
