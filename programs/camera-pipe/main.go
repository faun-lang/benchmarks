// Camera pipe: turn a generated Bayer raw image into sharpened 8-bit colour.
package main

import (
	"fmt"
	"math"
	"os"
	"strconv"
)

// The colour matrix at 3700 K in Q8.8, each row's offset last.
var matrix = [3][4]int32{
	{548, -103, 7, -10220},
	{-96, 373, 61, -7254},
	{-30, -260, 882, -5562},
}

func nextRandom(state *uint64) uint64 {
	*state += 0x9e3779b97f4a7c15
	z := *state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

// Smooth gradients in tiles, mosaiced green-red over blue-green, with noise and hot pixels.
func generate(n int) []uint16 {
	raw := make([]uint16, 0, n*n)
	var state uint64
	for y := 0; y < n; y++ {
		for x := 0; x < n; x++ {
			var base int
			if x%2 == y%2 {
				base = 32 + 768*y/n
			} else if y%2 == 0 {
				base = 32 + 768*x/n
			} else {
				base = 32 + 384*(x+y)/n
			}
			if (x/32+y/32)%2 == 1 {
				base += 160
			}
			r := nextRandom(&state)
			if r>>54 == 0 {
				raw = append(raw, 1023)
			} else {
				raw = append(raw, uint16(base+int(r&63)))
			}
		}
	}
	return raw
}

func avg(a, b int32) int32 {
	return (a + b + 1) / 2
}

func abs(a int32) int32 {
	if a < 0 {
		return -a
	}
	return a
}

// Each raw pixel no brighter than the brightest of its four neighbours of the same colour.
func suppressed(raw []uint16, n, x, y int) uint16 {
	i := y*n + x
	brightest := max(raw[i-2], raw[i+2], raw[i-2*n], raw[i+2*n])
	return min(raw[i], brightest)
}

// Green at red or blue sites, along whichever direction changes least.
func green(along, alongNext, across, acrossNext uint16) uint16 {
	a, an := int32(along), int32(alongNext)
	c, cn := int32(across), int32(acrossNext)
	if abs(c-cn) < abs(a-an) {
		return uint16(avg(c, cn))
	}
	return uint16(avg(a, an))
}

// Gamma 2 and contrast 50, for black at 25 and white at 1023.
func makeCurve() []uint8 {
	b := 2 - math.Sqrt(2)
	a := 2 - float64(2*b)
	curve := make([]uint8, 1024)
	for v := 26; v < 1024; v++ {
		g := math.Sqrt(float64(v-25) / 998)
		var z float64
		if g > 0.5 {
			h := 1 - g
			z = 1 - (float64(float64(a*h)*h) + float64(b*h))
		} else {
			z = float64(float64(a*g)*g) + float64(b*g)
		}
		curve[v] = uint8(float64(z*255) + 0.5)
	}
	return curve
}

// Colour-correct a demosaiced pixel and look each channel up in the curve.
func put(curve, out []uint8, r, g, b int32) {
	for c, row := range matrix {
		v := (row[3] + row[0]*r + row[1]*g + row[2]*b) >> 8
		out[c] = curve[min(max(v, 0), 1023)]
	}
}

func main() {
	n := 1024
	if len(os.Args) > 1 {
		n, _ = strconv.Atoi(os.Args[1])
	}
	raw := generate(n)

	p := (n - 4) / 2
	gr, rr := make([]uint16, p*p), make([]uint16, p*p)
	bb, gb := make([]uint16, p*p), make([]uint16, p*p)
	for y := 0; y < p; y++ {
		for x := 0; x < p; x++ {
			i, rx, ry := y*p+x, 2*x+2, 2*y+2
			gr[i] = suppressed(raw, n, rx, ry)
			rr[i] = suppressed(raw, n, rx+1, ry)
			bb[i] = suppressed(raw, n, rx, ry+1)
			gb[i] = suppressed(raw, n, rx+1, ry+1)
		}
	}

	gR, gB := make([]uint16, p*p), make([]uint16, p*p)
	for y := 1; y < p-1; y++ {
		for x := 1; x < p-1; x++ {
			i := y*p + x
			gR[i] = green(gb[i-p], gb[i], gr[i+1], gr[i])
			gB[i] = green(gr[i+p], gr[i], gb[i-1], gb[i])
		}
	}

	curve := makeCurve()
	m := n - 12
	image := make([]uint8, m*m*3)
	at := func(plane []uint16, i int) int32 { return int32(plane[i]) }
	for y := 2; y < p-2; y++ {
		for x := 2; x < p-2; x++ {
			i := y*p + x
			rGr := at(gr, i) - avg(at(gR, i), at(gR, i-1)) + avg(at(rr, i-1), at(rr, i))
			bGr := at(gr, i) - avg(at(gB, i), at(gB, i-p)) + avg(at(bb, i), at(bb, i-p))
			rGb := at(gb, i) - avg(at(gR, i), at(gR, i+p)) + avg(at(rr, i), at(rr, i+p))
			bGb := at(gb, i) - avg(at(gB, i), at(gB, i+1)) + avg(at(bb, i), at(bb, i+1))

			downLeft := i + p - 1
			rB := at(gB, i) - avg(at(gR, i), at(gR, downLeft)) + avg(at(rr, i), at(rr, downLeft))
			if abs(at(rr, i)-at(rr, downLeft)) >= abs(at(rr, i-1)-at(rr, i+p)) {
				rB = at(gB, i) - avg(at(gR, i-1), at(gR, i+p)) + avg(at(rr, i-1), at(rr, i+p))
			}
			upRight := i - p + 1
			bR := at(gR, i) - avg(at(gB, i), at(gB, upRight)) + avg(at(bb, i), at(bb, upRight))
			if abs(at(bb, i)-at(bb, upRight)) >= abs(at(bb, i+1)-at(bb, i-p)) {
				bR = at(gR, i) - avg(at(gB, i+1), at(gB, i-p)) + avg(at(bb, i+1), at(bb, i-p))
			}

			top := ((2*y-4)*m + 2*x - 4) * 3
			bottom := top + 3*m
			put(curve, image[top:], rGr, at(gr, i), bGr)
			put(curve, image[top+3:], at(rr, i), at(gR, i), bR)
			put(curve, image[bottom:], rB, at(gB, i), at(bb, i))
			put(curve, image[bottom+3:], rGb, at(gb, i), bGb)
		}
	}

	// Sharpen by the image less its [1 2 1] blur, and sum and hash what comes out.
	var sums [3]uint64
	var hash uint64 = 0xcbf29ce484222325
	pixel := func(i int) int32 { return int32(image[i]) }
	blurred := func(i int) int32 { return avg(avg(pixel(i-3*m), pixel(i+3*m)), pixel(i)) }
	for y := 1; y < m-1; y++ {
		for x := 1; x < m-1; x++ {
			for c := 0; c < 3; c++ {
				i := (y*m+x)*3 + c
				unsharp := avg(avg(blurred(i-3), blurred(i+3)), blurred(i))
				v := uint64(min(max(2*pixel(i)-unsharp, 0), 255))
				sums[c] += v
				hash = (hash ^ v) * 0x100000001b3
			}
		}
	}
	fmt.Printf("%d %d %d\n%d\n", sums[0], sums[1], sums[2], hash)
}
