// Regex NFA: match generated log lines against a regular expression by stepping a Thompson NFA's set of states over each byte.
package main

import (
	"fmt"
	"os"
	"slices"
	"strconv"
)

const (
	rangeOp = iota
	splitOp
	jumpOp
	matchOp
)

type instruction struct {
	op   int
	a, b int
}

// .*(err|warn)[0-9]+:[a-z]+(dx|vk)[0-9a-f]+
var program = []instruction{
	{splitOp, 1, 3}, {rangeOp, 0, 255}, {jumpOp, 0, 0},
	{splitOp, 4, 8}, {rangeOp, 'e', 'e'}, {rangeOp, 'r', 'r'}, {rangeOp, 'r', 'r'}, {jumpOp, 12, 0},
	{rangeOp, 'w', 'w'}, {rangeOp, 'a', 'a'}, {rangeOp, 'r', 'r'}, {rangeOp, 'n', 'n'},
	{rangeOp, '0', '9'}, {splitOp, 12, 14},
	{rangeOp, ':', ':'},
	{rangeOp, 'a', 'z'}, {splitOp, 15, 17},
	{splitOp, 18, 21}, {rangeOp, 'd', 'd'}, {rangeOp, 'x', 'x'}, {jumpOp, 23, 0}, {rangeOp, 'v', 'v'}, {rangeOp, 'k', 'k'},
	{splitOp, 24, 26}, {rangeOp, '0', '9'}, {jumpOp, 27, 0}, {rangeOp, 'a', 'f'}, {splitOp, 23, 28},
	{matchOp, 0, 0},
}

var entries = []string{
	"err42:shddx3f", "warn7:qvk0a", "err:shddx3f", "note42:shddx3f",
	"warn13_shddx3f", "err5:shdgl3f", "warn99:vk", "err1:abvkf",
}

// add adds state s to the set, following splits and jumps.
func add(set []int, s int) []int {
	switch inst := program[s]; inst.op {
	case splitOp:
		return add(add(set, inst.a), inst.b)
	case jumpOp:
		return add(set, inst.a)
	}
	if slices.Contains(set, s) {
		return set
	}
	return append(set, s)
}

func matches(line []byte) bool {
	current := add(nil, 0)
	var next []int
	for _, b := range line {
		next = next[:0]
		for _, s := range current {
			inst := program[s]
			if inst.op == matchOp {
				return true
			}
			if int(b) >= inst.a && int(b) <= inst.b {
				next = add(next, s+1)
			}
		}
		current, next = next, current
	}
	return slices.ContainsFunc(current, func(s int) bool { return program[s].op == matchOp })
}

func nextRandom(state *uint64) uint64 {
	*state += 0x9e3779b97f4a7c15
	z := *state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func main() {
	lines, _ := strconv.Atoi(os.Args[1])
	var state uint64
	matched, sum := 0, 0
	var line [64]byte
	for n := range lines {
		r := nextRandom(&state)
		for i := range line {
			line[i] = byte('a' + (r+uint64(7*i))%26)
		}
		copy(line[r>>16%32:], entries[r>>8&7])
		if matches(line[:]) {
			matched++
			sum += n
		}
	}
	fmt.Println(matched, sum)
}
