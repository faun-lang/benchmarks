// FFT: in-place radix-2 Cooley-Tukey transforms of 262,144 complex doubles, one for each pass, and a sum of samples of each.
// hbench's benchmarks/11_fft/bench.go (BSD-3-Clause), changed to take its size as its argument and to round each product with float64(…), which keeps Go from fusing it with an addition, as no other language does.
package main

import (
	"fmt"
	"math"
	"os"
	"strconv"
)

const (
	fftN = 262144
	pi   = 3.14159265358979323846
)

func fftInplace(re, im []float64) {
	n := len(re)
	j := 0
	for i := 1; i < n; i++ {
		bit := n >> 1
		for (j & bit) != 0 {
			j ^= bit
			bit >>= 1
		}
		j ^= bit
		if i < j {
			re[i], re[j] = re[j], re[i]
			im[i], im[j] = im[j], im[i]
		}
	}

	for length := 2; length <= n; length <<= 1 {
		half := length >> 1
		ang := -2.0 * pi / float64(length)
		wlenR := math.Cos(ang)
		wlenI := math.Sin(ang)
		for i := 0; i < n; i += length {
			wr := 1.0
			wi := 0.0
			for k := 0; k < half; k++ {
				u := i + k
				v := u + half
				vr := float64(re[v]*wr) - float64(im[v]*wi)
				vi := float64(re[v]*wi) + float64(im[v]*wr)
				ur := re[u]
				ui := im[u]
				re[u] = ur + vr
				im[u] = ui + vi
				re[v] = ur - vr
				im[v] = ui - vi
				nwr := float64(wr*wlenR) - float64(wi*wlenI)
				nwi := float64(wr*wlenI) + float64(wi*wlenR)
				wr = nwr
				wi = nwi
			}
		}
	}
}

func main() {
	passes := 12
	if len(os.Args) > 1 {
		passes, _ = strconv.Atoi(os.Args[1])
	}
	re := make([]float64, fftN)
	im := make([]float64, fftN)

	sumR := 0.0
	sumI := 0.0
	for p := 0; p < passes; p++ {
		for i := 0; i < fftN; i++ {
			v1 := (i*73 + p*31 + 19) & 1023
			v2 := (i*19 + p*97 + 7) & 1023
			re[i] = (float64(v1) - 512.0) / 512.0
			im[i] = (float64(v2) - 512.0) / 1024.0
		}
		fftInplace(re, im)
		for i := 0; i < fftN; i += 17 {
			sumR += re[i]
			sumI += im[i]
		}
	}

	adjR := 0.5
	if sumR < 0.0 {
		adjR = -0.5
	}
	adjI := 0.5
	if sumI < 0.0 {
		adjI = -0.5
	}
	qr := int64(float64(sumR*100.0) + adjR)
	qi := int64(float64(sumI*100.0) + adjI)
	fmt.Printf("RESULT=%d:%d\n", qr, qi)
}
