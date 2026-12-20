// Local Laplacian: bring out an image's detail with Laplacian pyramids at eight intensity levels.
package main

import (
	"fmt"
	"os"
	"strconv"
)

// A product added to another value is rounded with float64(…), which keeps
// Go from fusing the two into one instruction, as no other language does.

const (
	levels = 8
	depth  = 8
)

// SplitMix64.
type random struct{ state uint64 }

func (r *random) next() uint64 {
	r.state += 0x9e3779b97f4a7c15
	z := r.state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func (r *random) uniform() float64 { return float64(r.next()>>11) / 9007199254740992.0 }

func clamp(i, n int) int { return min(max(i, 0), n-1) }

// far gives the other coarse pixel that fine pixel i lies between: the next for an odd i, the one before for an even one.
func far(i int) int {
	if i%2 == 1 {
		return i/2 + 1
	}
	return i/2 - 1
}

// downsample filters an image n across by [1 3 3 1] / 8 down its columns and then along its rows, keeping every other pixel.
func downsample(f []float64, n int) []float64 {
	m := (n + 1) / 2
	rows := make([]float64, m*n)
	for y := range m {
		for x := range n {
			rows[y*n+x] = (f[clamp(2*y-1, n)*n+x] + float64(3*(f[clamp(2*y, n)*n+x]+f[clamp(2*y+1, n)*n+x])) + f[clamp(2*y+2, n)*n+x]) / 8
		}
	}
	out := make([]float64, m*m)
	for y := range m {
		row := rows[y*n : (y+1)*n]
		for x := range m {
			out[y*m+x] = (row[clamp(2*x-1, n)] + float64(3*(row[clamp(2*x, n)]+row[clamp(2*x+1, n)])) + row[clamp(2*x+2, n)]) / 8
		}
	}
	return out
}

// upsample stretches an image m across to n across along its rows and then down its columns.
func upsample(c []float64, m, n int) []float64 {
	rows := make([]float64, n*m)
	for y := range m {
		for x := range n {
			rows[y*n+x] = float64(0.75*c[y*m+x/2]) + float64(0.25*c[y*m+clamp(far(x), m)])
		}
	}
	out := make([]float64, n*n)
	for y := range n {
		for x := range n {
			out[y*n+x] = float64(0.75*rows[y/2*n+x]) + float64(0.25*rows[clamp(far(y), m)*n+x])
		}
	}
	return out
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	var sizes [depth]int
	sizes[0] = n
	for j := 1; j < depth; j++ {
		sizes[j] = (sizes[j-1] + 1) / 2
	}

	r := random{42}
	gray := make([]float64, n*n)
	for y := range n {
		for x := range n {
			gray[y*n+x] = float64(0.75*(float64(x+y)/float64(2*n))) + float64(0.25*r.uniform())
		}
	}

	span := 256 * (levels - 1)
	remap := make([]float64, 2*span+1)
	for i := range remap {
		t := float64(i-span) / 256
		remap[i] = t / (1 + float64(t*t)) / (levels - 1)
	}

	var input, output [depth][]float64
	input[0] = gray
	for j := 1; j < depth; j++ {
		input[j] = downsample(input[j-1], sizes[j-1])
	}
	for j := range depth {
		output[j] = make([]float64, sizes[j]*sizes[j])
	}

	for k := range levels {
		g := make([]float64, n*n)
		for i, v := range gray {
			g[i] = v + remap[int(v*(levels-1)*256)+256*(levels-1-k)]
		}
		for j := range depth {
			var coarse, up []float64
			if j+1 < depth {
				coarse = downsample(g, sizes[j])
				up = upsample(coarse, sizes[j+1], sizes[j])
			}
			for i := range sizes[j] * sizes[j] {
				detail := g[i]
				if up != nil {
					detail -= up[i]
				}
				level := input[j][i] * (levels - 1)
				low := min(int(level), levels-2)
				above := level - float64(low)
				if k == low {
					output[j][i] += float64((1 - above) * detail)
				} else if k == low+1 {
					output[j][i] += float64(above * detail)
				}
			}
			g = coarse
		}
	}

	for j := depth - 2; j >= 0; j-- {
		up := upsample(output[j+1], sizes[j+1], sizes[j])
		for i := range output[j] {
			output[j][i] += up[i]
		}
	}

	sum := 0
	for _, v := range output[0] {
		sum += int(float64(min(max(v, 0), 1)*255) + 0.5)
	}
	fmt.Println(sum)
}
