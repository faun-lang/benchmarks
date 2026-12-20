// Raytrace: trace a ray through each pixel of a picture of six shiny spheres over a checkered floor.
package main

import (
	"fmt"
	"math"
	"os"
	"strconv"
)

type vec struct{ x, y, z float64 }

func (a vec) add(b vec) vec { return vec{a.x + b.x, a.y + b.y, a.z + b.z} }
func (a vec) sub(b vec) vec { return vec{a.x - b.x, a.y - b.y, a.z - b.z} }

// Each product is rounded on its own, with float64(…), so that Go does not fuse it with an addition, as no other language does.
func (a vec) scale(k float64) vec { return vec{float64(a.x * k), float64(a.y * k), float64(a.z * k)} }
func (a vec) dot(b vec) float64   { return float64(a.x*b.x) + float64(a.y*b.y) + float64(a.z*b.z) }
func (a vec) unit() vec           { return a.scale(1 / math.Sqrt(a.dot(a))) }

type sphere struct {
	center      vec
	radius      float64
	color       vec
	reflectance float64
}

var spheres = []sphere{
	{vec{0.0, 0.0, -4.5}, 1.0, vec{0.90, 0.25, 0.20}, 0.35},
	{vec{-2.1, -0.2, -5.2}, 0.8, vec{0.20, 0.85, 0.30}, 0.25},
	{vec{2.0, 0.1, -5.0}, 0.9, vec{0.20, 0.45, 0.95}, 0.45},
	{vec{-0.8, 1.2, -6.2}, 0.7, vec{0.95, 0.85, 0.20}, 0.30},
	{vec{1.1, -0.4, -3.2}, 0.45, vec{0.85, 0.30, 0.90}, 0.50},
	{vec{-1.2, -0.55, -3.4}, 0.35, vec{0.25, 0.90, 0.90}, 0.40},
}

var light = vec{4.0, 6.0, -1.0}

type hit struct {
	distance      float64
	normal, color vec
	reflectance   float64
}

// meet says how far along the ray from from in direction dir it meets the sphere, or infinity.
func (s *sphere) meet(from, dir vec) float64 {
	offset := from.sub(s.center)
	b := offset.dot(dir)
	d := float64(b*b) - (offset.dot(offset) - float64(s.radius*s.radius))
	if d <= 0 {
		return math.Inf(1)
	}
	t := -b - math.Sqrt(d)
	if t < 1e-4 {
		t = -b + math.Sqrt(d)
	}
	if t < 1e-4 {
		return math.Inf(1)
	}
	return t
}

func nearest(from, dir vec) hit {
	h := hit{distance: math.Inf(1)}
	for i := range spheres {
		s := &spheres[i]
		if t := s.meet(from, dir); t < h.distance {
			normal := from.add(dir.scale(t)).sub(s.center).scale(1 / s.radius)
			h = hit{t, normal, s.color, s.reflectance}
		}
	}
	if t := (-1 - from.y) / dir.y; dir.y < 0 && t < h.distance {
		p := from.add(dir.scale(t))
		color := vec{0.20, 0.22, 0.26}
		if int(math.Floor(p.x)+math.Floor(p.z))%2 != 0 {
			color = vec{0.85, 0.85, 0.85}
		}
		h = hit{t, vec{0, 1, 0}, color, 0.2}
	}
	return h
}

func shadowed(from, dir vec, distance float64) bool {
	for i := range spheres {
		if spheres[i].meet(from, dir) < distance {
			return true
		}
	}
	return false
}

func trace(from, dir vec) vec {
	var color vec
	weight := 1.0
	for range 4 {
		h := nearest(from, dir)
		if math.IsInf(h.distance, 1) {
			sky := 0.5 * (dir.y + 1)
			blue := vec{0.15 + float64(0.35*sky), 0.25 + float64(0.45*sky), 0.45 + float64(0.50*sky)}
			return color.add(blue.scale(weight))
		}
		n := h.normal
		from = from.add(dir.scale(h.distance)).add(n.scale(1e-4))
		toLight := light.sub(from)
		distance := math.Sqrt(toLight.dot(toLight))
		towards := toLight.scale(1 / distance)
		diffuse, highlight := 0.0, 0.0
		if n.dot(towards) > 0 && !shadowed(from, towards, distance) {
			diffuse = n.dot(towards)
			if c := n.dot(towards.sub(dir).unit()); c > 0 {
				for range 5 {
					c *= c
				}
				highlight = 0.6 * c
			}
		}
		lit := h.color.scale(0.14 + float64(0.86*diffuse)).add(vec{highlight, highlight, highlight})
		color = color.add(lit.scale(weight * (1 - h.reflectance)))
		weight *= h.reflectance
		dir = dir.sub(n.scale(2 * dir.dot(n))).unit()
	}
	return color
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	size := float64(n)
	camera := vec{0.0, 0.35, 1.2}
	var sum vec
	for y := range n {
		for x := range n {
			pixel := vec{2*(float64(x)+0.5)/size - 1, 1 - 2*(float64(y)+0.5)/size, -1.6}
			c := trace(camera, pixel.unit())
			sum = sum.add(vec{min(max(c.x, 0), 1), min(max(c.y, 0), 1), min(max(c.z, 0), 1)})
		}
	}
	pixels := size * size
	fmt.Printf("%.6f %.6f %.6f\n", sum.x/pixels, sum.y/pixels, sum.z/pixels)
}
