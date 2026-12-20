// Mandelbrot: draw the Mandelbrot set as a PBM bitmap, eight pixels to a byte.
package main

import (
	"bufio"
	"fmt"
	"os"
	"strconv"
)

// float64(…) rounds the product, which keeps Go from fusing it with the sum.
func inSet(cr, ci float64) bool {
	var zr, zi, tr, ti float64
	for i := 0; i < 50 && tr+ti <= 4; i++ {
		zi = float64(2*zr*zi) + ci
		zr = tr - ti + cr
		tr = zr * zr
		ti = zi * zi
	}
	return tr+ti <= 4
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	out := bufio.NewWriter(os.Stdout)
	defer out.Flush()
	fmt.Fprintf(out, "P4\n%d %d\n", n, n)
	for y := range n {
		ci := 2*float64(y)/float64(n) - 1
		for x := 0; x < n; x += 8 {
			var b byte
			for bit := x; bit < x+8; bit++ {
				b <<= 1
				if bit < n && inSet(2*float64(bit)/float64(n)-1.5, ci) {
					b |= 1
				}
			}
			out.WriteByte(b)
		}
	}
}
