// Baskets: add up each small order by product in a hash map of its own, and price it.
package main

import (
	"fmt"
	"os"
	"strconv"
)

func mix(i uint64) uint64 {
	z := i + 0x9e3779b97f4a7c15
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func main() {
	n, _ := strconv.ParseUint(os.Args[1], 10, 64)
	products := 0
	var free, total uint64
	for order := range n {
		basket := map[uint64]uint64{}
		lines := mix(9*order)%8 + 1
		for line := uint64(1); line <= lines; line++ {
			r := mix(9*order + line)
			basket[r%30] += (r>>32)%3 + 1
		}
		products += len(basket)
		for product, quantity := range basket {
			free += quantity / 3
			total += (quantity - quantity/3) * (99 + 50*product)
		}
	}
	fmt.Printf("products %d\nfree %d\ntotal %d\n", products, free, total)
}
