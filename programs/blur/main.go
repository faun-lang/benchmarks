// Blur: soften a square image of bytes 64 times, each pixel with the eight around it.
package main

import (
	"fmt"
	"os"
	"strconv"
)

func blur(n int, from, to []byte) {
	for y := 1; y < n-1; y++ {
		for x := 1; x < n-1; x++ {
			i := y*n + x
			sum := int(from[i-n-1]) + 2*int(from[i-n]) + int(from[i-n+1]) +
				2*int(from[i-1]) + 4*int(from[i]) + 2*int(from[i+1]) +
				int(from[i+n-1]) + 2*int(from[i+n]) + int(from[i+n+1])
			to[i] = byte(sum / 16)
		}
	}
}

func main() {
	n := 1024
	if len(os.Args) > 1 {
		n, _ = strconv.Atoi(os.Args[1])
	}
	a := make([]byte, n*n)
	b := make([]byte, n*n)
	random := uint64(12345)
	for i := range a {
		random ^= random << 13
		random ^= random >> 7
		random ^= random << 17
		a[i] = byte(random)
	}
	for range 32 {
		blur(n, a, b)
		blur(n, b, a)
	}
	total := 0
	for _, pixel := range a {
		total += int(pixel)
	}
	fmt.Println(total)
}
