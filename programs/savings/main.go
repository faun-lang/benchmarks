// Savings: add interest to every account in a hash map, month after month.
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
	accounts := map[uint64]uint64{}
	for i := range n {
		accounts[mix(i)] = 100 * (i%1000 + 1)
	}

	deposits := n / 100
	for month := range uint64(120) {
		for k := range deposits {
			r := mix(n + month*deposits + k)
			accounts[mix(r%n)] += (r>>32)%10000 + 1
		}
		for number, balance := range accounts {
			accounts[number] = balance + balance/1000
		}
	}

	var total, checksum uint64
	for number, balance := range accounts {
		total += balance
		checksum += number * balance
	}
	fmt.Printf("accounts %d\ntotal %d\nchecksum %d\n", len(accounts), total, checksum)
}
