// Mandelbrot: the set on an N by N grid as a PBM bitmap, a pixel set where its
// point stays within two of zero for fifty steps.
package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"strconv"
)

// inside says whether the point (cr, ci) stays within two of zero for fifty
// steps.
func inside(cr, ci float64) bool {
	var zr, zi, tr, ti float64
	for i := 0; i < 50 && tr+ti <= 4; i++ {
		zi = 2*zr*zi + ci
		zr = tr - ti + cr
		tr = zr * zr
		ti = zi * zi
	}
	return tr+ti <= 4
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: mandelbrot N")
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	out := bufio.NewWriter(os.Stdout)
	defer out.Flush()
	fmt.Fprintf(out, "P4\n%d %d\n", n, n)
	for y := range n {
		ci := 2*float64(y)/float64(n) - 1
		// Eight pixels to a byte, the first the most significant.
		for b := 0; b < (n+7)/8; b++ {
			var bits byte
			for bit := range 8 {
				x := b*8 + bit
				bits <<= 1
				if x < n && inside(2*float64(x)/float64(n)-1.5, ci) {
					bits |= 1
				}
			}
			out.WriteByte(bits)
		}
	}
}
