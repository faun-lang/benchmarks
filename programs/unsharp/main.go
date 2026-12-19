// Unsharp: sharpen a colour image by its difference from a Gaussian blur of
// its gray, after Halide's apps/unsharp (MIT), over a window of a taller
// image that moves down a row each round.
// A product added to another value is rounded with float32(…), which keeps
// Go from fusing the two into one instruction, as no other language does.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const rounds = 16

// Halide's kernel for a sigma of 1.5, exp(-x^2 / (2 sigma^2)) / (sqrt(2 pi) sigma)
// for x from 0 to 3, worked out in floats.
var kernel = [4]float32{0.265961498, 0.212965325, 0.109340042, 0.0359939747}

func next(x uint64) uint64 {
	x ^= x << 13
	x ^= x >> 7
	x ^= x << 17
	return x
}

// The sharpened image of the colour planes, each w by h, into out, using
// gray and blurY for scratch.
func unsharp(planes [3][]float32, w, h int, gray, blurY, out []float32) {
	red, green, blue := planes[0], planes[1], planes[2]
	n := w * h
	for i := range n {
		gray[i] = float32(0.299*red[i]) + float32(0.587*green[i]) + float32(0.114*blue[i])
	}
	for y := range h {
		var rows [7][]float32
		for d := -3; d <= 3; d++ {
			rows[d+3] = gray[min(max(y+d, 0), h-1)*w:][:w]
		}
		for x := range w {
			blurY[y*w+x] = float32(kernel[0]*rows[3][x]) + float32(kernel[1]*(rows[2][x]+rows[4][x])) +
				float32(kernel[2]*(rows[1][x]+rows[5][x])) + float32(kernel[3]*(rows[0][x]+rows[6][x]))
		}
	}
	for y := range h {
		row := blurY[y*w:][:w]
		for x := range w {
			at := func(d int) float32 { return row[min(max(x+d, 0), w-1)] }
			blurX := float32(kernel[0]*row[x]) + float32(kernel[1]*(at(-1)+at(1))) +
				float32(kernel[2]*(at(-2)+at(2))) + float32(kernel[3]*(at(-3)+at(3)))
			i := y*w + x
			sharpen := float32(2*gray[i]) - blurX
			ratio := sharpen / gray[i]
			for c, plane := range planes {
				out[c*n+i] = ratio * plane[i]
			}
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
	gray, blurY, output := make([]float32, n), make([]float32, n), make([]float32, 3*n)
	// Each output value, in thousandths, cut to a whole number and summed.
	checksum := int64(0)
	for round := range rounds {
		plane := func(c int) []float32 { return input[c*stride+round*w:][:n] }
		unsharp([3][]float32{plane(0), plane(1), plane(2)}, w, h, gray, blurY, output)
		for _, v := range output {
			checksum += int64(v * 1000)
		}
	}
	fmt.Printf("%d\n%d\n", w, checksum)
}
