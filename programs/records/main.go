// Records: log events of four kinds, and add the log up ten times.
package main

import (
	"fmt"
	"os"
	"strconv"
)

type event interface {
	weight(pass int64) int64
}

type tick struct{}

type move struct {
	id     int32
	dx, dy int16
}

type say struct {
	id   int32
	word string
}

type quit struct {
	id   int32
	code uint8
}

// SplitMix64.
type random uint64

func (r *random) next() uint64 {
	*r += 0x9e3779b97f4a7c15
	z := uint64(*r)
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func (r *random) below(n uint64) uint64 {
	return r.next() % n
}

func (r *random) event() event {
	switch kind := r.below(8); {
	case kind < 4:
		id := int32(r.below(100000))
		dx := int16(r.below(201)) - 100
		return move{id, dx, int16(r.below(201)) - 100}
	case kind < 6:
		id := int32(r.below(100000))
		word := make([]byte, 4+r.below(12))
		for i := range word {
			word[i] = byte('a' + r.below(26))
		}
		return say{id, string(word)}
	case kind < 7:
		id := int32(r.below(100000))
		return quit{id, uint8(r.below(256))}
	default:
		return tick{}
	}
}

func (tick) weight(pass int64) int64 { return 1 }

func (m move) weight(pass int64) int64 {
	return int64(m.id) + pass*int64(m.dx) + int64(m.dy)
}

func (s say) weight(pass int64) int64 {
	return int64(s.id) + pass*int64(len(s.word)) + int64(s.word[0])
}

func (q quit) weight(pass int64) int64 {
	return int64(q.id) + pass*int64(q.code)
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	var r random
	log := make([]event, n)
	for i := range log {
		log[i] = r.event()
	}
	var total int64
	for pass := range int64(10) {
		for _, e := range log {
			total += e.weight(pass)
		}
	}
	fmt.Println(total)
}
