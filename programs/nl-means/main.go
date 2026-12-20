// NL-means: denoise an image, each pixel the mean of those around it weighted by how alike their patches are.
package main

import (
	"fmt"
	"os"
	"strconv"
)

// A product added to another value is rounded with float64(…), which keeps
// Go from fusing the two into one instruction, as no other language does.

// Offsets and patches both reach 3 pixels each way: a 7 by 7 window, 7 by 7 patches.
const radius = 3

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

func pixel(image []float64, n, x, y int) float64 {
	return image[min(max(y, 0), n-1)*n+min(max(x, 0), n-1)]
}

// weight is near exp(-distance / 0.7): (1 - distance / 180) to the 256th power, by squaring eight times.
func weight(distance float64) float64 {
	w := 1 - distance/180
	if w < 0 {
		return 0
	}
	for range 8 {
		w *= w
	}
	return w
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	r := random{42}
	image := make([]float64, n*n)
	for y := range n {
		for x := range n {
			image[y*n+x] = float64(0.75*(float64(x+y)/float64(2*n))) + float64(0.25*r.uniform())
		}
	}

	side := 2*radius + 1
	p := n + side - 1
	differences := make([]float64, p*p)
	columns := make([]float64, n*p)
	sums := make([]float64, n*n)
	weights := make([]float64, n*n)
	for dy := -radius; dy <= radius; dy++ {
		for dx := -radius; dx <= radius; dx++ {
			for y := range p {
				for x := range p {
					d := pixel(image, n, x-radius, y-radius) - pixel(image, n, x-radius+dx, y-radius+dy)
					differences[y*p+x] = d * d
				}
			}
			for y := range n {
				for x := range p {
					sum := 0.0
					for t := range side {
						sum += differences[(y+t)*p+x]
					}
					columns[y*p+x] = sum
				}
			}
			for y := range n {
				for x := range n {
					distance := 0.0
					for _, c := range columns[y*p+x : y*p+x+side] {
						distance += c
					}
					w := weight(distance)
					sums[y*n+x] += float64(w * pixel(image, n, x+dx, y+dy))
					weights[y*n+x] += w
				}
			}
		}
	}

	sum := 0
	for i := range sums {
		sum += int(float64(sums[i]/weights[i]*255) + 0.5)
	}
	fmt.Println(sum)
}
