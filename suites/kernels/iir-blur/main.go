// IIR blur: blur a colour image by a first-order recursive filter run down
// and back up its columns, then its rows, after Halide's apps/iir_blur (MIT),
// over a window of a taller image that moves down a row each round.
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

// The plane in, w by h, blurred down its columns into blur and written
// transposed into out, h by w.
func blurColsTranspose(in []float32, w, h int, alpha float32, blur, out []float32) {
	copy(blur[:w], in[:w])
	for y := 1; y < h; y++ {
		for x := range w {
			blur[y*w+x] = float32((1-alpha)*blur[(y-1)*w+x]) + float32(alpha*in[y*w+x])
		}
	}
	for y := h - 2; y >= 0; y-- {
		for x := range w {
			blur[y*w+x] = float32((1-alpha)*blur[(y+1)*w+x]) + float32(alpha*blur[y*w+x])
		}
	}
	for y := range h {
		for x := range w {
			out[x*h+y] = blur[y*w+x]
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
	blur, across, output := make([]float32, n), make([]float32, n), make([]float32, n)
	alpha := float32(0.5)
	// Each output value, in millionths, cut to a whole number and summed.
	checksum := int64(0)
	for round := range rounds {
		for c := range 3 {
			plane := input[c*stride+round*w:][:n]
			blurColsTranspose(plane, w, h, alpha, blur, across)
			blurColsTranspose(across, h, w, alpha, blur, output)
			for _, v := range output {
				checksum += int64(v * 1000000)
			}
		}
	}
	fmt.Printf("%d\n%d\n", w, checksum)
}
