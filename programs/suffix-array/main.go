// Suffix array: sort the suffixes of a generated text by prefix doubling, then find their common prefixes by Kasai's algorithm.
package main

import (
	"fmt"
	"os"
	"strconv"
)

func nextRandom(state *uint64) uint64 {
	*state += 0x9e3779b97f4a7c15
	z := *state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

// generate returns now and then a letter, and otherwise a copy of a stretch of the text so far.
func generate(length int) []byte {
	text := make([]byte, 0, length+64)
	var state uint64
	for len(text) < length {
		r := nextRandom(&state)
		if len(text) < 64 || r%4 == 0 {
			text = append(text, byte('a'+r/4%4))
		} else {
			count := int(8 + r/16%56)
			from := int((r >> 32) % uint64(len(text)))
			for i := from; i < from+count; i++ {
				text = append(text, text[i])
			}
		}
	}
	return text[:length]
}

// sortByRank sorts order stably by rank into sa; ranks are below len(count).
func sortByRank(order, rank []uint32, count []uint32, sa []uint32) {
	clear(count)
	for _, r := range rank {
		count[r]++
	}
	for c := 1; c < len(count); c++ {
		count[c] += count[c-1]
	}
	for j := len(order) - 1; j >= 0; j-- {
		i := order[j]
		count[rank[i]]--
		sa[count[rank[i]]] = i
	}
}

// suffixArray numbers ranks from 1, and ranks a position past the end 0.
func suffixArray(text []byte) []uint32 {
	n := len(text)
	sa := make([]uint32, n)
	order := make([]uint32, n)
	rank := make([]uint32, n)
	next := make([]uint32, n)
	count := make([]uint32, max(n, 255)+1)
	for i, b := range text {
		order[i] = uint32(i)
		rank[i] = uint32(b)
	}
	sortByRank(order, rank, count[:256], sa)
	for k := 1; ; k *= 2 {
		// By the rank k further on: those past the end first, then in the order of sa.
		order = order[:0]
		for i := max(n-k, 0); i < n; i++ {
			order = append(order, uint32(i))
		}
		for _, i := range sa {
			if int(i) >= k {
				order = append(order, i-uint32(k))
			}
		}
		sortByRank(order, rank, count[:rank[sa[n-1]]+1], sa)
		after := func(i int) uint32 {
			if i+k < n {
				return rank[i+k]
			}
			return 0
		}
		next[sa[0]] = 1
		for j := 1; j < n; j++ {
			a, b := int(sa[j-1]), int(sa[j])
			next[b] = next[a]
			if rank[a] != rank[b] || after(a) != after(b) {
				next[b]++
			}
		}
		rank, next = next, rank
		if int(rank[sa[n-1]]) == n {
			return sa
		}
	}
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	text := generate(n)
	sa := suffixArray(text)

	rank := make([]int, n)
	for r, i := range sa {
		rank[i] = r
	}
	var sum uint64
	largest, h := 0, 0
	for i := range n {
		if rank[i] == 0 {
			h = 0
			continue
		}
		j := int(sa[rank[i]-1])
		for i+h < n && j+h < n && text[i+h] == text[j+h] {
			h++
		}
		sum += uint64(h)
		largest = max(largest, h)
		h = max(h-1, 0)
	}

	var checksum uint64 = 0xcbf29ce484222325
	for _, i := range sa {
		checksum = (checksum ^ uint64(i)) * 0x100000001b3
	}
	fmt.Printf("%d %d\n%d\n", sum, largest, checksum)
}
