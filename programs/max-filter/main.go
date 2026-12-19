// Max filter: the brightest value within a circle of radius 26 around each
// pixel of a colour image, after Halide's apps/max_filter (MIT), over a
// window of a taller image that moves down a row each round.
package main

import (
	"fmt"
	"math/bits"
	"os"
	"strconv"
)

const (
	rounds = 2
	radius = 26
	// The halvings of the tallest column a pixel looks along: ceil(log2(radius)) + 1.
	slices = 6
)

func next(x uint64) uint64 {
	x ^= x << 13
	x ^= x >> 7
	x ^= x << 17
	return x
}

// A column across the circle: the rows above and below the pixel to read,
// and the slice to read them from, which together span the circle's height
// there.
type column struct {
	dx, first, second, slice int
}

// The plane in, w by h, filtered into out. levels holds slices planes,
// each w wide, from radius + 1 rows above the image to its last row; slice t
// holds the brightest of each 2^t rows going down.
func maxFilter(in []float32, w, h int, levels [][]float32, out []float32) {
	top := radius + 1
	row := func(y int) int { return (y + top) * w }
	for y := -top; y < h; y++ {
		from := min(max(y, 0), h-1) * w
		copy(levels[0][row(y):][:w], in[from:][:w])
	}
	for t := 1; t < slices; t++ {
		last, slice := levels[t-1], levels[t]
		for y := -top; y < h; y++ {
			// Rows past the last are the last, in every slice.
			below := min(y+1<<(t-1), h-1)
			for x := range w {
				slice[row(y)+x] = max(last[row(y)+x], last[row(below)+x])
			}
		}
	}
	var columns []column
	for dx := -radius; dx <= radius; dx++ {
		height := 0
		for dy := 0; dy <= radius; dy++ {
			if float32(dx*dx+dy*dy) < (radius+0.25)*(radius+0.25) {
				height++
			}
		}
		t := min(max(height, 0), radius+1)
		// floor(log2(2t + 1))
		slice := min(max(bits.Len(uint(2*t+1))-1, 0), slices)
		second := t + 1 - min(max(1<<slice, 0), 2*radius)
		columns = append(columns, column{dx, -t, second, slice})
	}
	for y := range h {
		for x := range w {
			best := float32(0)
			for _, c := range columns {
				at := min(max(x+c.dx, 0), w-1)
				a := levels[c.slice][row(y+c.first)+at]
				b := levels[c.slice][row(y+c.second)+at]
				best = max(best, max(a, b))
			}
			out[y*w+x] = best
		}
	}
}

func main() {
	w, _ := strconv.Atoi(os.Args[1])
	h := w
	// Each colour plane is rounds rows taller than a round's window.
	stride, n := w*(h+rounds), w*h
	input := make([]float32, 3*stride)
	r := uint64(12345)
	for i := range input {
		r = next(r)
		input[i] = float32(r%65535+1) / 65535
	}
	levels := make([][]float32, slices)
	for t := range levels {
		levels[t] = make([]float32, (h+radius+1)*w)
	}
	output := make([]float32, n)
	// The sum of every output value, in 65535ths, cut to a whole number.
	checksum := int64(0)
	for round := range rounds {
		for c := range 3 {
			maxFilter(input[c*stride+round*w:][:n], w, h, levels, output)
			for _, v := range output {
				checksum += int64(v * 65535)
			}
		}
	}
	fmt.Printf("%d\n%d\n", w, checksum)
}
