// Histogram: equalize the brightness of a colour image of bytes by its
// histogram, keeping its colour, after Halide's apps/hist (MIT), over a
// window of a taller image that moves down a row each round.
// A product added to another value is rounded with float32(…), which keeps
// Go from fusing the two into one instruction, as no other language does.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const rounds = 12

func next(x uint64) uint64 {
	x ^= x << 13
	x ^= x >> 7
	x ^= x << 17
	return x
}

func clamp(v, lo, hi float32) float32 {
	return min(max(v, lo), hi)
}

// The colour planes, each w by h, equalized into out, using luma for
// scratch.
func equalize(red, green, blue []uint8, w, h int, luma []float32, out []uint8) {
	n := w * h
	var hist [256]int32
	for i := range n {
		luma[i] = float32(0.299*float32(red[i])) + float32(0.587*float32(green[i])) +
			float32(0.114*float32(blue[i]))
		hist[int(clamp(luma[i], 0, 255))]++
	}
	var cdf [256]int32
	cdf[0] = hist[0]
	for b := 1; b < 256; b++ {
		cdf[b] = cdf[b-1] + hist[b]
	}
	scale := 255 / float32(h*w)
	for i := range n {
		y := luma[i]
		cr := float32((float32(red[i])-y)*0.713) + 128
		cb := float32((float32(blue[i])-y)*0.564) + 128
		eq := clamp(float32(cdf[uint8(clamp(y, 0, 255))])*scale, 0, 255)
		out[i] = uint8(clamp(eq+float32((cr-128)*1.4), 0, 255))
		out[n+i] = uint8(clamp(eq-float32(0.343*(cb-128))-float32(0.711*(cr-128)), 0, 255))
		out[2*n+i] = uint8(clamp(eq+float32(1.765*(cb-128)), 0, 255))
	}
}

func main() {
	w, _ := strconv.Atoi(os.Args[1])
	h := w
	// Each colour plane is rounds rows taller than a round's window.
	stride, n := w*(h+rounds), w*h
	input := make([]uint8, 3*stride)
	r := uint64(12345)
	for i := range input {
		r = next(r)
		input[i] = uint8(r % 256)
	}
	luma, output := make([]float32, n), make([]uint8, 3*n)
	// The sum of every byte of every round's output.
	checksum := int64(0)
	for round := range rounds {
		plane := func(c int) []uint8 { return input[c*stride+round*w:][:n] }
		equalize(plane(0), plane(1), plane(2), w, h, luma, output)
		for _, v := range output {
			checksum += int64(v)
		}
	}
	fmt.Printf("%d\n%d\n", w, checksum)
}
