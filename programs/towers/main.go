// Towers: solve the towers of Hanoi again and again, each pile a linked stack of disks.
package main

import (
	"fmt"
	"os"
	"strconv"
)

type disk struct {
	size  int
	below *disk
}

type towers struct {
	piles [3]*disk
	moves int
}

func (t *towers) put(pile int, d *disk) {
	if top := t.piles[pile]; top != nil && d.size > top.size {
		panic("a larger disk on a smaller one")
	}
	d.below = t.piles[pile]
	t.piles[pile] = d
}

func (t *towers) take(pile int) *disk {
	d := t.piles[pile]
	t.piles[pile] = d.below
	return d
}

func (t *towers) move(disks, from, to int) {
	if disks == 0 {
		return
	}
	via := 3 - from - to
	t.move(disks-1, from, via)
	t.put(to, t.take(from))
	t.moves++
	t.move(disks-1, via, to)
}

func main() {
	runs, _ := strconv.Atoi(os.Args[1])
	var t towers
	sizes := 0
	for run := range runs {
		for size := run + 12; size >= run; size-- {
			t.put(0, &disk{size: size})
		}
		t.move(13, 0, 1)
		for t.piles[1] != nil {
			sizes += t.take(1).size
		}
	}
	fmt.Println(t.moves, sizes)
}
