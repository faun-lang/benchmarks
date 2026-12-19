// Mandelbrot: the Mandelbrot set on a square grid, a bit for each point, and an FNV-1a hash of the bitmap.
// hbench's benchmarks/04_mandelbrot/bench.go (BSD-3-Clause), changed to take its size as its argument and to round each product with float64(…), which keeps Go from fusing it with an addition, as no other language does.
package main

import (
	"fmt"
	"os"
	"strconv"
)

func runMandelbrot(w, h, maxIter int) (uint64, uint64) {
	rowBytes := w >> 3
	img := make([]byte, rowBytes*h)

	var inside uint64
	invW := 2.0 / float64(w)
	invH := 2.0 / float64(h)

	for y := 0; y < h; y++ {
		ci := float64(y)*invH - 1.0
		row := img[y*rowBytes : (y+1)*rowBytes]
		var byteAcc byte
		for x := 0; x < w; x++ {
			cr := float64(x)*invW - 1.5
			zr, zi := 0.0, 0.0
			iter := 0
			for iter < maxIter {
				zr2 := float64(zr * zr)
				zi2 := float64(zi * zi)
				if zr2+zi2 > 4.0 {
					break
				}
				zi = float64(2.0*zr*zi) + ci
				zr = zr2 - zi2 + cr
				iter++
			}
			byteAcc <<= 1
			if iter == maxIter {
				byteAcc |= 1
				inside++
			}
			if (x & 7) == 7 {
				row[x>>3] = byteAcc
				byteAcc = 0
			}
		}
	}

	var hash uint64 = 14695981039346656037
	for _, b := range img {
		hash = (hash ^ uint64(b)) * 1099511628211
	}

	return inside, hash
}

func main() {
	size := 2048
	if len(os.Args) > 1 {
		size, _ = strconv.Atoi(os.Args[1])
	}
	inside, hash := runMandelbrot(size, size, 256)
	fmt.Printf("RESULT=%d:%d\n", inside, hash)
}
