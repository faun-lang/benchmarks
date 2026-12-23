// Varint: write signed numbers as ZigZag varints and read them back.
package main

import (
	"fmt"
	"os"
	"strconv"
)

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	var bytes []byte
	state := 1
	for range n {
		state = state * 48271 % 2147483647
		width := 1 << (1 + state%31)
		x := state%width - width/2
		value := 2 * x
		if x < 0 {
			value = -2*x - 1
		}
		for value >= 128 {
			bytes = append(bytes, byte((value&127)|128))
			value >>= 7
		}
		bytes = append(bytes, byte(value))
	}

	total, byteSum, value, shift := 0, 0, 0, 0
	for _, b := range bytes {
		byteSum += int(b)
		value |= int(b&127) << shift
		if b < 128 {
			if value&1 == 0 {
				total += value / 2
			} else {
				total += -(value / 2) - 1
			}
			shift, value = 0, 0
		} else {
			shift += 7
		}
	}
	fmt.Println(len(bytes), byteSum, total)
}
