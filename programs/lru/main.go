// LRU: a cache of fixed capacity that evicts the least recently used entry.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const (
	capacity = 32768
	keys     = 65536
)

type entry struct {
	key, value     uint32
	previous, next int
}

// The entries are linked by their indices in a list from the most recently
// used to the least, around entry 0, which holds no key.
type lru struct {
	entries []entry
	index   map[uint32]int
}

func (c *lru) unlink(e int) {
	c.entries[c.entries[e].previous].next = c.entries[e].next
	c.entries[c.entries[e].next].previous = c.entries[e].previous
}

func (c *lru) pushFront(e int) {
	first := c.entries[0].next
	c.entries[e].previous = 0
	c.entries[e].next = first
	c.entries[first].previous = e
	c.entries[0].next = e
}

func (c *lru) get(key uint32) (uint32, bool) {
	e, found := c.index[key]
	if !found {
		return 0, false
	}
	c.unlink(e)
	c.pushFront(e)
	return c.entries[e].value, true
}

func (c *lru) put(key, value uint32) {
	e, found := c.index[key]
	switch {
	case found:
		c.unlink(e)
	case len(c.entries) <= capacity:
		c.entries = append(c.entries, entry{})
		e = len(c.entries) - 1
		c.index[key] = e
	default:
		e = c.entries[0].previous
		c.unlink(e)
		delete(c.index, c.entries[e].key)
		c.index[key] = e
	}
	c.entries[e].key = key
	c.entries[e].value = value
	c.pushFront(e)
}

var seed uint64

func randomKey() uint32 {
	seed = seed*6364136223846793005 + 1442695040888963407
	return uint32((seed >> 32) % keys)
}

func main() {
	steps, _ := strconv.ParseUint(os.Args[1], 10, 32)
	cache := lru{
		entries: make([]entry, 1, capacity+1),
		index:   make(map[uint32]int, capacity),
	}
	var hits, misses, sum uint64
	for step := range uint32(steps) {
		if value, found := cache.get(randomKey()); found {
			hits++
			sum += uint64(value)
		} else {
			misses++
		}
		cache.put(randomKey(), step)
	}
	fmt.Println(hits, misses, sum)
}
