// Harris: the Harris corner response of a colour image, after Halide's
// apps/harris (MIT), over a window of a taller image that moves down a row
// each round.
// A product added to another value is rounded with float32(…), which keeps
// Go from fusing the two into one instruction, as no other language does.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const rounds = 16

func next(x uint64) uint64 {
	x ^= x << 13
	x ^= x >> 7
	x ^= x << 17
	return x
}

// The sum of the nine values of f, w wide, around (x, y).
func sum3x3(f []float32, w, x, y int) float32 {
	above, row, below := f[(y-1)*w:], f[y*w:], f[(y+1)*w:]
	return above[x-1] + row[x-1] + below[x-1] + above[x] + row[x] + below[x] +
		above[x+1] + row[x+1] + below[x+1]
}

type scratch struct {
	gray, ixx, iyy, ixy []float32
}

// The response at each pixel three in from the edge of the colour planes,
// each w by h, into out.
func harris(red, green, blue []float32, w, h int, s *scratch, out []float32) {
	for i := range w * h {
		s.gray[i] = float32(0.299*red[i]) + float32(0.587*green[i]) + float32(0.114*blue[i])
	}
	gray := s.gray
	for y := 1; y < h-1; y++ {
		above, row, below := gray[(y-1)*w:], gray[y*w:], gray[(y+1)*w:]
		for x := 1; x < w-1; x++ {
			iy := float32(above[x-1]*(-1.0/12)) + float32(below[x-1]*(1.0/12)) +
				float32(above[x]*(-2.0/12)) + float32(below[x]*(2.0/12)) +
				float32(above[x+1]*(-1.0/12)) + float32(below[x+1]*(1.0/12))
			ix := float32(above[x-1]*(-1.0/12)) + float32(above[x+1]*(1.0/12)) +
				float32(row[x-1]*(-2.0/12)) + float32(row[x+1]*(2.0/12)) +
				float32(below[x-1]*(-1.0/12)) + float32(below[x+1]*(1.0/12))
			i := y*w + x
			s.ixx[i] = ix * ix
			s.iyy[i] = iy * iy
			s.ixy[i] = ix * iy
		}
	}
	for y := 3; y < h-3; y++ {
		for x := 3; x < w-3; x++ {
			sxx, syy, sxy := sum3x3(s.ixx, w, x, y), sum3x3(s.iyy, w, x, y), sum3x3(s.ixy, w, x, y)
			det := float32(sxx*syy) - float32(sxy*sxy)
			trace := sxx + syy
			out[y*w+x] = det - float32(0.04*trace*trace)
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
	s := scratch{make([]float32, n), make([]float32, n), make([]float32, n), make([]float32, n)}
	output := make([]float32, n)
	// Each response inside the border, in millionths, cut to a whole number
	// and summed.
	checksum := int64(0)
	for round := range rounds {
		plane := func(c int) []float32 { return input[c*stride+round*w:][:n] }
		harris(plane(0), plane(1), plane(2), w, h, &s, output)
		for y := 3; y < h-3; y++ {
			for x := 3; x < w-3; x++ {
				checksum += int64(output[y*w+x] * 1000000)
			}
		}
	}
	fmt.Printf("%d\n%d\n", w, checksum)
}
