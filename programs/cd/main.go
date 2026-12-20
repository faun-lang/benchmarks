// CD: detect aircraft that come within a mile of each other, testing only those that share a voxel.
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
	width  = 1000.0
	height = 10.0
)

type vector struct{ x, y, z float64 }

func (v vector) minus(w vector) vector { return vector{v.x - w.x, v.y - w.y, v.z - w.z} }

func (v vector) dot(w vector) float64 {
	return float64(v.x*w.x) + float64(v.y*w.y) + float64(v.z*w.z)
}

type aircraft struct{ position, velocity vector }

type motion struct{ from, to vector }

type voxel struct{ x, y int64 }

// between gives the times from 0 to 1 at which a point moving from `from` by
// `by` is within half a mile of the voxel that starts at `low`, as the first
// and last.
func between(low, from, by float64) (float64, float64) {
	low, high := low-0.5, low+2.5
	if by == 0 {
		if low <= from && from <= high {
			return 0, 1
		}
		return 1, 0
	}
	a, b := (low-from)/by, (high-from)/by
	return min(a, b), max(a, b)
}

// touches says whether the motion passes within half a mile of the voxel, seen from above.
func (m *motion) touches(v voxel) bool {
	firstX, lastX := between(float64(2*v.x), m.from.x, m.to.x-m.from.x)
	firstY, lastY := between(float64(2*v.y), m.from.y, m.to.y-m.from.y)
	return max(firstX, firstY, 0) <= min(lastX, lastY, 1)
}

// collides says whether the two aircraft come within a mile of each other during their motions.
func (m *motion) collides(o *motion) bool {
	p := o.from.minus(m.from)
	w := o.to.minus(o.from).minus(m.to.minus(m.from))
	a, b, c := w.dot(w), 2*p.dot(w), p.dot(p)-1
	if a == 0 {
		return c <= 0
	}
	discriminant := float64(b*b) - float64(4*a*c)
	if discriminant < 0 {
		return false
	}
	root := math.Sqrt(discriminant)
	return (-b-root)/(2*a) <= 1 && (-b+root)/(2*a) >= 0
}

type splitMix64 uint64

func (s *splitMix64) next() uint64 {
	*s += 0x9e3779b97f4a7c15
	z := uint64(*s)
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func (s *splitMix64) uniform() float64 { return float64(s.next()>>11) / 9007199254740992.0 }

// fly moves along one axis, bouncing off the walls at 0 and limit.
func fly(position, velocity *float64, limit float64) {
	*position += *velocity
	if *position < 0 {
		*position = -*position
		*velocity = -*velocity
	} else if *position > limit {
		*position = limit - (*position - limit)
		*velocity = -*velocity
	}
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	depth := float64(n) / 50
	random := splitMix64(42)
	planes := make([]aircraft, n)
	for i := range planes {
		planes[i].position = vector{random.uniform() * width, random.uniform() * depth, random.uniform() * height}
		planes[i].velocity = vector{float64(random.uniform()*2) - 1, float64(random.uniform()*2) - 1, float64(random.uniform()*0.2) - 0.1}
	}

	var entries, pairs, collisions int
	motions := make([]motion, n)
	for range frames {
		for i := range planes {
			a := &planes[i]
			from := a.position
			fly(&a.position.x, &a.velocity.x, width)
			fly(&a.position.y, &a.velocity.y, depth)
			fly(&a.position.z, &a.velocity.z, height)
			motions[i] = motion{from, a.position}
		}

		voxels := make(map[voxel][]int)
		for i := range motions {
			m := &motions[i]
			x0 := int64(math.Floor((min(m.from.x, m.to.x) - 0.5) / 2))
			x1 := int64(math.Floor((max(m.from.x, m.to.x) + 0.5) / 2))
			y0 := int64(math.Floor((min(m.from.y, m.to.y) - 0.5) / 2))
			y1 := int64(math.Floor((max(m.from.y, m.to.y) + 0.5) / 2))
			for x := x0; x <= x1; x++ {
				for y := y0; y <= y1; y++ {
					if v := (voxel{x, y}); m.touches(v) {
						voxels[v] = append(voxels[v], i)
					}
				}
			}
		}

		for _, group := range voxels {
			entries += len(group)
			for i, a := range group {
				for _, b := range group[i+1:] {
					pairs++
					if motions[a].collides(&motions[b]) {
						collisions++
					}
				}
			}
		}
	}
	fmt.Println(entries, pairs, collisions)
}
