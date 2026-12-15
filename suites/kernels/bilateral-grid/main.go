// Bilateral grid: smooth a gray image but not across its edges, by gathering
// it into a coarse grid of places and brightnesses, blurring the grid and
// reading each pixel back out of it, after Halide's apps/bilateral_grid
// (MIT), over a window of a taller image that moves down a row each round.
// A product added to another value is rounded with float32(…), which keeps
// Go from fusing the two into one instruction, as no other language does.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const (
	rounds = 12
	// Pixels across a cell of the grid.
	sSigma = 8
	// Cells along the grid's brightness: those a pixel is read from.
	depth = 12
)

func next(x uint64) uint64 {
	x ^= x << 13
	x ^= x >> 7
	x ^= x << 17
	return x
}

func lerp(a, b, t float32) float32 {
	return float32(a*(1-t)) + float32(b*t)
}

// A grid is gw by gh by depth cells, with two more past each edge for the
// blur, each a sum of brightnesses and a count.
type grid struct {
	gw, gh int
	cells  [][2]float32
}

func newGrid(gw, gh int) grid {
	return grid{gw, gh, make([][2]float32, (gw+4)*(gh+4)*(depth+4))}
}

func (g grid) at(x, y, z int) int {
	return ((z+2)*(g.gh+4)+y+2)*(g.gw+4) + x + 2
}

// src blurred by 1 4 6 4 1 into dst, between cells step apart, at every
// cell from (x0, y0, z0) up to (x1, y1, z1).
func blur(src, dst grid, step, x0, x1, y0, y1, z0, z1 int) {
	for z := z0; z < z1; z++ {
		for y := y0; y < y1; y++ {
			for x := x0; x < x1; x++ {
				i := src.at(x, y, z)
				for c := range 2 {
					dst.cells[i][c] = src.cells[i-2*step][c] + float32(src.cells[i-step][c]*4) +
						float32(src.cells[i][c]*6) + float32(src.cells[i+step][c]*4) +
						src.cells[i+2*step][c]
				}
			}
		}
	}
}

// in, w by h, smoothed into out, using the grids for scratch.
func bilateral(in []float32, w, h int, rSigma float32, hist, bz, bx, by grid, out []float32) {
	gw, gh := hist.gw, hist.gh
	clear(hist.cells)
	// Each cell gathers the sSigma by sSigma pixels around it, those past an
	// edge taking the edge's.
	for y := -2; y < gh+2; y++ {
		for x := -2; x < gw+2; x++ {
			for ry := range sSigma {
				for rx := range sSigma {
					px := min(max(x*sSigma+rx-sSigma/2, 0), w-1)
					py := min(max(y*sSigma+ry-sSigma/2, 0), h-1)
					val := min(max(in[py*w+px], 0), 1)
					zi := int(float32(val*(1/rSigma)) + 0.5)
					i := hist.at(x, y, zi)
					hist.cells[i][0] += val
					hist.cells[i][1] += 1
				}
			}
		}
	}
	stepY := gw + 4
	stepZ := stepY * (gh + 4)
	blur(hist, bz, stepZ, -2, gw+2, -2, gh+2, 0, depth)
	blur(bz, bx, 1, 0, gw, -2, gh+2, 0, depth)
	blur(bx, by, stepY, 0, gw, 0, gh, 0, depth)
	// Each pixel is the blurred grid between the eight cells around it.
	for y := range h {
		for x := range w {
			val := min(max(in[y*w+x], 0), 1)
			zv := val * (1 / rSigma)
			zi := int(zv)
			zf := zv - float32(zi)
			xf := float32(x%sSigma) / sSigma
			yf := float32(y%sSigma) / sSigma
			xi, yi := x/sSigma, y/sSigma
			var result [2]float32
			for c := range 2 {
				g := func(x, y, z int) float32 { return by.cells[by.at(x, y, z)][c] }
				result[c] = lerp(lerp(lerp(g(xi, yi, zi), g(xi+1, yi, zi), xf),
					lerp(g(xi, yi+1, zi), g(xi+1, yi+1, zi), xf), yf),
					lerp(lerp(g(xi, yi, zi+1), g(xi+1, yi, zi+1), xf),
						lerp(g(xi, yi+1, zi+1), g(xi+1, yi+1, zi+1), xf), yf),
					zf)
			}
			out[y*w+x] = result[0] / result[1]
		}
	}
}

func main() {
	w, _ := strconv.Atoi(os.Args[1])
	h := w
	// The image is rounds rows taller than a round's window.
	input := make([]float32, w*(h+rounds))
	r := uint64(12345)
	for i := range input {
		r = next(r)
		input[i] = float32(r%65535+1) / 65535
	}
	// Cells reach one past the last pixel's, for reading between them.
	gw, gh := (w-1)/sSigma+2, (h-1)/sSigma+2
	hist, bz, bx, by := newGrid(gw, gh), newGrid(gw, gh), newGrid(gw, gh), newGrid(gw, gh)
	n := w * h
	output := make([]float32, n)
	// Each output value, in millionths, cut to a whole number and summed.
	checksum := int64(0)
	for round := range rounds {
		bilateral(input[round*w:][:n], w, h, 0.1, hist, bz, bx, by, output)
		for _, v := range output {
			checksum += int64(v * 1000000)
		}
	}
	fmt.Printf("%d\n%d\n", w, checksum)
}
