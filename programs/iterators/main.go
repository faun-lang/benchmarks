// Iterators: filter and map a long sequence of numbers, and sum what is left.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
)

func mix(i uint64) uint64 {
	z := i + 0x9e3779b97f4a7c15
	z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9
	z = (z ^ (z >> 27)) * 0x94d049bb133111eb
	return z ^ (z >> 31)
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: iterators N")
	}
	n, err := strconv.ParseUint(os.Args[1], 10, 64)
	if err != nil {
		log.Fatal(err)
	}
	var count, sum, largest uint64
	for round := range uint64(10) {
		var kept uint64
		for i := round * n; i < round*n+n; i++ {
			a := mix(i) % 1000
			if a%3 == 0 {
				continue
			}
			b := a * a
			k := kept
			kept++
			if k%2 != 0 {
				continue
			}
			c := b + k
			count++
			sum += c
			largest = max(largest, c)
		}
	}
	fmt.Printf("count %d\nsum %d\nlargest %d\n", count, sum, largest)
}
