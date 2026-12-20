// Histogram: equalise the brightness of colour frames through a histogram of it.
package main

import (
	"fmt"
	"os"
	"strconv"
)

// A product added to another value is rounded with float64(…), which keeps
// Go from fusing the two into one instruction, as no other language does.

const (
	size   = 512
	pixels = size * size
)

type pixel struct{ red, green, blue uint8 }

type splitMix64 uint64

func (s *splitMix64) next() uint64 {
	*s += 0x9e3779b97f4a7c15
	z := uint64(*s)
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func luma(p pixel) float64 {
	return float64(0.299*float64(p.red)) + float64(0.587*float64(p.green)) + float64(0.114*float64(p.blue))
}

// The value clamped to 0 to 255 and truncated.
func toByte(value float64) int { return int(min(max(value, 0), 255)) }

func main() {
	frames, _ := strconv.Atoi(os.Args[1])
	random := splitMix64(42)
	image := make([]pixel, pixels)
	red, green, blue := 0, 0, 0
	for range frames {
		for y := range size {
			for x := range size {
				noise := random.next()
				image[y*size+x] = pixel{
					uint8(x*192/size) + uint8(noise&63),
					uint8(y*192/size) + uint8(noise>>8&63),
					uint8((x+y)*96/size) + uint8(noise>>16&63),
				}
			}
		}

		var cdf [256]int
		for _, p := range image {
			cdf[toByte(luma(p))]++
		}
		for level := 1; level < 256; level++ {
			cdf[level] += cdf[level-1]
		}

		for _, p := range image {
			y := luma(p)
			cr := float64((float64(p.red)-y)*0.713) + 128
			cb := float64((float64(p.blue)-y)*0.564) + 128
			equalised := float64(cdf[toByte(y)]) * (255.0 / pixels)
			red += toByte(equalised + float64((cr-128)*1.4))
			green += toByte(equalised - float64(0.343*(cb-128)) - float64(0.711*(cr-128)))
			blue += toByte(equalised + float64(1.765*(cb-128)))
		}
	}
	fmt.Println(red, green, blue)
}
