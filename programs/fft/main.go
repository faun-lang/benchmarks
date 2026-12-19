// FFT: transform 262,144 complex numbers by a radix-2 fast Fourier transform, again and again.
package main

import (
	"fmt"
	"math"
	"os"
	"strconv"
)

const n = 262144

type complex struct{ re, im float64 }

// Each product is rounded on its own, with float64(…), so that Go does not fuse it with the addition, as no other language does.
func (a complex) mul(b complex) complex {
	return complex{float64(a.re*b.re) - float64(a.im*b.im), float64(a.re*b.im) + float64(a.im*b.re)}
}

func fft(x []complex) {
	for i, j := 1, 0; i < len(x); i++ {
		bit := len(x) >> 1
		for ; j&bit != 0; bit >>= 1 {
			j ^= bit
		}
		j ^= bit
		if i < j {
			x[i], x[j] = x[j], x[i]
		}
	}
	for size := 2; size <= len(x); size <<= 1 {
		angle := -2 * math.Pi / float64(size)
		turn := complex{math.Cos(angle), math.Sin(angle)}
		for start := 0; start < len(x); start += size {
			w := complex{1, 0}
			for k := start; k < start+size/2; k++ {
				u, v := x[k], x[k+size/2].mul(w)
				x[k] = complex{u.re + v.re, u.im + v.im}
				x[k+size/2] = complex{u.re - v.re, u.im - v.im}
				w = w.mul(turn)
			}
		}
	}
}

func main() {
	passes, _ := strconv.Atoi(os.Args[1])
	x := make([]complex, n)
	var sum complex
	for pass := range passes {
		for i := range x {
			x[i].re = (float64((i*73+pass*31+19)&1023) - 512) / 512
			x[i].im = (float64((i*19+pass*97+7)&1023) - 512) / 1024
		}
		fft(x)
		for i := 0; i < n; i += 17 {
			sum.re += x[i].re
			sum.im += x[i].im
		}
	}
	fmt.Printf("%.6f %.6f\n", sum.re, sum.im)
}
