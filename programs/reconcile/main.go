// Reconcile: settle invoices in a hash map against payments, and add up what is still owed.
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
	unpaid := map[uint64]uint64{}
	for i := range n {
		unpaid[mix(i)] = i%1000 + 1
	}

	sent := n
	settled, mistaken := 0, 0
	for j := range 4 * n {
		if j%2 == 0 {
			unpaid[mix(sent)] = sent%1000 + 1
			sent++
		}
		r := mix(4*n + j)
		number := mix(r % sent)
		paid := (r>>32)%1000 + 1
		owed, found := unpaid[number]
		switch {
		case !found:
			mistaken++
		case owed > paid:
			unpaid[number] = owed - paid
		default:
			delete(unpaid, number)
			settled++
		}
	}

	var owing, checksum uint64
	for number, owed := range unpaid {
		owing += owed
		checksum += number * owed
	}
	fmt.Printf("settled %d\nmistaken %d\nunpaid %d\nowing %d %d\n", settled, mistaken, len(unpaid), owing, checksum)
}
