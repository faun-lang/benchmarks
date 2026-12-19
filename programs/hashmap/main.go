// Hashmap: put, delete and look up keys in a hash table of its own, open addressing with linear probing.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const (
	empty = iota
	full
	deleted
)

type slot struct {
	key, value uint64
	state      int
}

type table struct {
	slots []slot
	used  int
}

// SplitMix64's finalizer.
func mix(key uint64) uint64 {
	key = (key ^ key>>30) * 0xbf58476d1ce4e5b9
	key = (key ^ key>>27) * 0x94d049bb133111eb
	return key ^ key>>31
}

// The slot that holds key, or else the empty slot where it would go.
func (t *table) probe(key uint64) *slot {
	mask := uint64(len(t.slots) - 1)
	for i := mix(key) & mask; ; i = (i + 1) & mask {
		s := &t.slots[i]
		if s.state == empty || s.state == full && s.key == key {
			return s
		}
	}
}

func (t *table) put(key, value uint64) {
	if t.used*10 >= len(t.slots)*7 {
		t.grow()
	}
	s := t.probe(key)
	if s.state == empty {
		t.used++
	}
	*s = slot{key, value, full}
}

func (t *table) grow() {
	old := t.slots
	*t = table{slots: make([]slot, 2*len(old))}
	for _, s := range old {
		if s.state == full {
			t.put(s.key, s.value)
		}
	}
}

func (t *table) delete(key uint64) {
	if s := t.probe(key); s.state == full {
		s.state = deleted
	}
}

func main() {
	n, _ := strconv.ParseUint(os.Args[1], 10, 64)
	t := table{slots: make([]slot, 16)}
	for key := range n {
		t.put(key, 2*key)
	}
	for key := uint64(0); key < n; key += 2 {
		t.delete(key)
	}
	for key := n; key < n+n/2; key++ {
		t.put(key, 2*key)
	}

	var found, sum uint64
	for key := range n + n/2 {
		if s := t.probe(key); s.state == full {
			found++
			sum += s.value
		}
	}
	fmt.Println(found, sum)
}
