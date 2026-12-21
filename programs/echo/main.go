// Echo: mix a byte signal with a delayed copy of itself 64 times.
package main

import (
	"fmt"
	"os"
	"strconv"
)

func echo(in, out []byte) {
	for i, sample := range in {
		if i < 4096 {
			out[i] = sample
		} else {
			out[i] = byte((int(sample) + int(in[i-4096])) / 2)
		}
	}
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	a, b := make([]byte, n), make([]byte, n)
	state := uint64(12345)
	for i := range a {
		state ^= state << 13
		state ^= state >> 7
		state ^= state << 17
		a[i] = byte(state)
	}
	for range 32 {
		echo(a, b)
		echo(b, a)
	}
	var total uint64
	for _, sample := range a {
		total += uint64(sample)
	}
	fmt.Println(total)
}
