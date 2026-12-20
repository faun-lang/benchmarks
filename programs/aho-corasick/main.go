// Aho-Corasick: find every occurrence of many generated patterns in a generated text with one automaton.
package main

import (
	"encoding/binary"
	"fmt"
	"os"
	"strconv"
)

const (
	letters  = 8
	patterns = 2000
)

func nextRandom(state *uint64) uint64 {
	*state += 0x9e3779b97f4a7c15
	z := *state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	var state uint64

	// The trie: node 0 is the root, and a child of 0 means none, since the root is no one's child.
	next := make([]uint32, letters)
	outputs := []uint64{0}
	ending := make([]int, 0, patterns)
	for range patterns {
		length := 4 + nextRandom(&state)%8
		node := 0
		for range length {
			c := int(nextRandom(&state) % letters)
			if next[node*letters+c] == 0 {
				next[node*letters+c] = uint32(len(outputs))
				next = append(next, make([]uint32, letters)...)
				outputs = append(outputs, 0)
			}
			node = int(next[node*letters+c])
		}
		ending = append(ending, node)
		outputs[node]++
	}

	// Breadth first, so a node's failure is settled before its children's;
	// a missing child becomes the failure's child, which makes next a complete automaton.
	fail := make([]int, len(outputs))
	var queue []int
	for _, child := range next[:letters] {
		if child != 0 {
			queue = append(queue, int(child))
		}
	}
	for head := 0; head < len(queue); head++ {
		node := queue[head]
		outputs[node] += outputs[fail[node]]
		for c := range letters {
			byFail := next[fail[node]*letters+c]
			if child := int(next[node*letters+c]); child == 0 {
				next[node*letters+c] = byFail
			} else {
				fail[child] = int(byFail)
				queue = append(queue, child)
			}
		}
	}

	text := make([]byte, 0, n+8)
	for len(text) < n {
		text = binary.LittleEndian.AppendUint64(text, nextRandom(&state)&0x0707070707070707)
	}
	text = text[:n]

	var matches uint64
	visits := make([]uint64, len(outputs))
	node := 0
	for _, letter := range text {
		node = int(next[node*letters+int(letter)])
		matches += outputs[node]
		visits[node]++
	}

	// Each visit to a node is a visit to every node on its failure chain; deepest first.
	for i := len(queue) - 1; i >= 0; i-- {
		visits[fail[queue[i]]] += visits[queue[i]]
	}
	var checksum uint64
	for _, node := range ending {
		checksum = checksum*31 + visits[node]
	}
	fmt.Printf("%d\n%d\n", matches, checksum)
}
