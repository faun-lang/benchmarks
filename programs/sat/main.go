// SAT: decide random 3-SAT instances by DPLL with two watched literals.
package main

import (
	"fmt"
	"os"
	"slices"
	"strconv"
)

// 4.26 clauses a variable, where random 3-SAT is hardest.
const (
	variables   = 60
	clauseCount = 256
)

func nextRandom(state *uint64) uint64 {
	*state += 0x9e3779b97f4a7c15
	z := *state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

// A literal is twice its variable, plus one if negated. A clause watches its first two.
type solver struct {
	clauses    [][3]int
	watches    [2 * variables][]int
	value      [variables]int // 1 true, -1 false, 0 not yet
	trail      []int
	propagated int
	decisions  int
}

func newSolver(clauses [][3]int) *solver {
	s := &solver{clauses: clauses, trail: make([]int, 0, variables)}
	for c, literals := range clauses {
		s.watches[literals[0]] = append(s.watches[literals[0]], c)
		s.watches[literals[1]] = append(s.watches[literals[1]], c)
	}
	return s
}

func (s *solver) truth(literal int) int {
	if literal&1 == 1 {
		return -s.value[literal>>1]
	}
	return s.value[literal>>1]
}

func (s *solver) assign(literal int) {
	s.value[literal>>1] = 1 - 2*(literal&1)
	s.trail = append(s.trail, literal)
}

// propagate reports whether the trail's literals imply others without making a clause false.
func (s *solver) propagate() bool {
	for s.propagated < len(s.trail) {
		falsified := s.trail[s.propagated] ^ 1
		s.propagated++
		watching := s.watches[falsified]
		kept := 0
		for i, c := range watching {
			literals := &s.clauses[c]
			if literals[0] == falsified {
				literals[0], literals[1] = literals[1], literals[0]
			}
			switch {
			case s.truth(literals[0]) > 0:
				watching[kept] = c
				kept++
			case s.truth(literals[2]) >= 0:
				literals[1], literals[2] = literals[2], literals[1]
				s.watches[literals[1]] = append(s.watches[literals[1]], c)
			case s.truth(literals[0]) == 0:
				watching[kept] = c
				kept++
				s.assign(literals[0])
			default:
				kept += copy(watching[kept:], watching[i:])
				s.watches[falsified] = watching[:kept]
				return false
			}
		}
		s.watches[falsified] = watching[:kept]
	}
	return true
}

func (s *solver) solve() bool {
	if !s.propagate() {
		return false
	}
	v := slices.Index(s.value[:], 0)
	if v < 0 {
		return true
	}
	s.decisions++
	mark := len(s.trail)
	for negated := range 2 {
		s.assign(2*v + negated)
		if s.solve() {
			return true
		}
		for _, literal := range s.trail[mark:] {
			s.value[literal>>1] = 0
		}
		s.trail = s.trail[:mark]
		s.propagated = mark
	}
	return false
}

func repeats(literals []int, variable int) bool {
	return slices.ContainsFunc(literals, func(literal int) bool { return literal>>1 == variable })
}

func generate(state *uint64) [][3]int {
	clauses := make([][3]int, clauseCount)
	for c := range clauses {
		for k := range 3 {
			r := nextRandom(state)
			for repeats(clauses[c][:k], int(r%variables)) {
				r = nextRandom(state)
			}
			clauses[c][k] = int(r%variables)*2 + int(r>>63)
		}
	}
	return clauses
}

func main() {
	instances, _ := strconv.Atoi(os.Args[1])
	var state uint64
	satisfiable, decisions := 0, 0
	for range instances {
		s := newSolver(generate(&state))
		if s.solve() {
			satisfiable++
		}
		decisions += s.decisions
	}
	fmt.Println(satisfiable, instances-satisfiable, decisions)
}
