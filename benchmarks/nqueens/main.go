// Nqueens: count the ways to place n queens on an n by n board, none attacking
// another, by extending every partial placement a row at a time.
// A Go translation of Koka's test/bench/cpp/nqueens.cpp (Apache-2.0). The
// placements are linked lists that share their tails, and the collector frees them.
package main

import (
	"fmt"
	"os"
	"strconv"
)

// A placement: the column of the queen in each row, the latest first.
type soln struct {
	head int
	tail *soln
}

type solns struct {
	head *soln
	tail *solns
}

func length(xs *solns) int {
	n := 0
	for ; xs != nil; xs = xs.tail {
		n++
	}
	return n
}

func safe(queen int, xs *soln) bool {
	diag := 1
	for cur := xs; cur != nil; cur = cur.tail {
		q := cur.head
		if queen == q || queen == q+diag || queen == q-diag {
			return false
		}
		diag++
	}
	return true
}

func appendSafe(k int, s *soln, acc *solns) *solns {
	for n := k; n > 0; n-- {
		if safe(n, s) {
			acc = &solns{&soln{n, s}, acc}
		}
	}
	return acc
}

func extend(n int, ss *solns) *solns {
	var acc *solns
	for cur := ss; cur != nil; cur = cur.tail {
		acc = appendSafe(n, cur.head, acc)
	}
	return acc
}

func findSolutions(n int) *solns {
	acc := &solns{nil, nil}
	for k := 0; k < n; k++ {
		acc = extend(n, acc)
	}
	return acc
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: nqueens N")
		os.Exit(2)
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		os.Exit(2)
	}
	fmt.Println(length(findSolutions(n)))
}
