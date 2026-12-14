// Towers: solve the towers of Hanoi for 13 disks, each disk a linked node, as many times as asked.
// A Go translation of Are We Fast Yet's benchmarks/C++/src/towers.h (MIT), changed to take its number of iterations as an argument and to build and move the tower on other piles in each run.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
)

type towersDisk struct {
	size int
	next *towersDisk
}

type towers struct {
	piles     [3]*towersDisk
	movesDone int
}

func (t *towers) pushDisk(disk *towersDisk, pile int) {
	top := t.piles[pile]
	if top != nil && disk.size >= top.size {
		log.Fatal("Cannot put a big disk on a smaller one")
	}
	disk.next = top
	t.piles[pile] = disk
}

func (t *towers) popDiskFrom(pile int) *towersDisk {
	top := t.piles[pile]
	if top == nil {
		log.Fatal("Attempting to remove a disk from an empty pile")
	}
	t.piles[pile] = top.next
	top.next = nil
	return top
}

func (t *towers) moveTopDisk(fromPile, toPile int) {
	t.pushDisk(t.popDiskFrom(fromPile), toPile)
	t.movesDone++
}

func (t *towers) buildTowerAt(pile, disks int) {
	for i := disks; i >= 0; i-- {
		t.pushDisk(&towersDisk{size: i}, pile)
	}
}

func (t *towers) moveDisks(disks, fromPile, toPile int) {
	if disks == 1 {
		t.moveTopDisk(fromPile, toPile)
	} else {
		otherPile := (3 - fromPile) - toPile
		t.moveDisks(disks-1, fromPile, otherPile)
		t.moveTopDisk(fromPile, toPile)
		t.moveDisks(disks-1, otherPile, toPile)
	}
}

// Which piles the tower is built on and moved to turns with each run, so
// that no two runs are alike.
func (t *towers) benchmark(run int) int {
	fromPile := run % 3
	toPile := (run + 1) % 3
	t.piles = [3]*towersDisk{}
	t.buildTowerAt(fromPile, 13)
	t.movesDone = 0
	t.moveDisks(13, fromPile, toPile)
	return t.movesDone
}

func verifyResult(result int) bool {
	return result == 8191
}

func main() {
	iterations := 0
	if len(os.Args) > 1 {
		iterations, _ = strconv.Atoi(os.Args[1])
	}
	if iterations <= 0 {
		fmt.Fprintln(os.Stderr, "usage: towers ITERATIONS")
		os.Exit(2)
	}
	var t towers
	total := 0
	for run := range iterations {
		result := t.benchmark(run)
		if !verifyResult(result) {
			fmt.Println("Benchmark failed with incorrect result")
			os.Exit(1)
		}
		total += result
	}
	fmt.Printf("ok\n%d\n", total)
}
