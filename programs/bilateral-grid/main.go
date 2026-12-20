// Bilateral grid: smooth an image but not its edges, through a coarse grid of its pixels by place and intensity.
package main

import (
	"fmt"
	"os"
	"strconv"
)

// A product added to another value is rounded with float64(…), which keeps
// Go from fusing the two into one instruction, as no other language does.

const (
	cell   = 8
	levels = 16
	depth  = 256/levels + 1
)

type splitMix64 uint64

func (s *splitMix64) next() uint64 {
	*s += 0x9e3779b97f4a7c15
	z := uint64(*s)
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

var weights = [5]float64{1, 4, 6, 4, 1}

// Each cell of from with its neighbours along one axis, weighted 1 4 6 4 1,
// into to. Neighbours along the axis are stride apart and it is extent long;
// cells past its ends count as zero.
func blur(from, to []float64, stride, extent int) {
	for i := range to {
		at := i / stride % extent
		sum := 0.0
		for k := -2; k <= 2; k++ {
			if at+k >= 0 && at+k < extent {
				sum += float64(weights[k+2] * from[i+k*stride])
			}
		}
		to[i] = sum
	}
}

// Blurs grid along intensity, across and down into blurred, overwriting grid
// on the way.
func blurGrid(grid, blurred []float64, width int) {
	blur(grid, blurred, 1, depth)
	blur(blurred, grid, depth, width)
	blur(grid, blurred, depth*width, width)
}

func lerp(a, b, t float64) float64 { return a + float64((b-a)*t) }

// The grid at pixel (x, y) of intensity k, between the eight cells around it.
func sample(grid []float64, width, x, y, k int) float64 {
	i := ((y/cell)*width+x/cell)*depth + k/levels
	across, down := depth, width*depth
	tx := float64(x%cell) / cell
	ty := float64(y%cell) / cell
	tz := float64(k%levels) / levels
	plane := func(i int) float64 {
		return lerp(lerp(grid[i], grid[i+across], tx), lerp(grid[i+down], grid[i+down+across], tx), ty)
	}
	return lerp(plane(i), plane(i+1), tz)
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	random := splitMix64(42)
	image := make([]uint8, n*n)
	for y := range n {
		for x := range n {
			square := (x/32 + y/32) % 2 * 128
			value := (x+y)*96/n + square + int(random.next()>>59) - 16
			image[y*n+x] = uint8(min(max(value, 0), 255))
		}
	}

	width := n/cell + 2
	sums := make([]float64, width*width*depth)
	counts := make([]float64, width*width*depth)
	for y := range n {
		for x := range n {
			k := int(image[y*n+x])
			i := ((y+cell/2)/cell*width+(x+cell/2)/cell)*depth + (k+levels/2)/levels
			sums[i] += float64(k)
			counts[i]++
		}
	}
	blurredSums := make([]float64, len(sums))
	blurredCounts := make([]float64, len(counts))
	blurGrid(sums, blurredSums, width)
	blurGrid(counts, blurredCounts, width)

	total, change := 0, 0
	for y := range n {
		for x := range n {
			k := int(image[y*n+x])
			smoothed := sample(blurredSums, width, x, y, k) / sample(blurredCounts, width, x, y, k)
			rounded := int(smoothed + 0.5)
			total += rounded
			change += max(rounded-k, k-rounded)
		}
	}
	fmt.Println(total, change)
}
