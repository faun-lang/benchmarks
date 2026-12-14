// Unionfind: join n nodes in four passes of unions by rank with path compression, then count those that are not roots.
// A Go translation of Lean 4's tests/bench/unionfind_clean.lean (Apache-2.0), changed to drop the fuel Lean needs to see that a walk ends.
package main

import (
	"errors"
	"fmt"
	"log"
	"os"
	"strconv"
)

type node = int

type nodeData struct {
	find node
	rank int
}

type ufData struct {
	data []nodeData
}

func (s *ufData) capacity() int {
	return len(s.data)
}

// The entry of n's root, every node on the way pointed at it.
func (s *ufData) findEntry(n node) nodeData {
	e := s.data[n]
	if e.find == n {
		return e
	}
	e1 := s.findEntry(e.find)
	s.data[n] = e1
	return e1
}

func (s *ufData) find(n node) node {
	return s.findEntry(n).find
}

func (s *ufData) mk() node {
	n := s.capacity()
	s.data = append(s.data, nodeData{find: n, rank: 1})
	return n
}

func (s *ufData) union(n1, n2 node) {
	r1 := s.findEntry(n1)
	r2 := s.findEntry(n2)
	if r1.find == r2.find {
		return
	}
	if r1.rank < r2.rank {
		s.data[r1.find] = nodeData{find: r2.find}
	} else if r1.rank == r2.rank {
		s.data[r1.find] = nodeData{find: r2.find}
		s.data[r2.find] = nodeData{find: r2.find, rank: r2.rank + 1}
	} else {
		s.data[r2.find] = nodeData{find: r1.find}
	}
}

func (s *ufData) mkNodes(n int) {
	for range n {
		s.mk()
	}
}

// Each node joined with the one d after it.
func (s *ufData) mergePack(d int) {
	for n := 0; n+d < s.capacity(); n++ {
		s.union(n, n+d)
	}
}

// How many nodes are not their own root.
func (s *ufData) numEqs() int {
	r := 0
	for n := range s.capacity() {
		if s.find(n) != n {
			r++
		}
	}
	return r
}

func test(n int) (int, error) {
	if n < 2 {
		return 0, errors.New("input must be greater than 1")
	}
	s := ufData{data: make([]nodeData, 0, n)}
	s.mkNodes(n)
	s.mergePack(50000)
	s.mergePack(10000)
	s.mergePack(5000)
	s.mergePack(1000)
	return s.numEqs(), nil
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: unionfind N")
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	v, err := test(n)
	if err != nil {
		fmt.Printf("Error : %v\n", err)
		os.Exit(1)
	}
	fmt.Printf("ok %d\n", v)
}
