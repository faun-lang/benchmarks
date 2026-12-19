// Nqueens: count the ways to place n queens on an n by n board, a row at a time.
package main

import (
	"fmt"
	"os"
	"strconv"
)

// A placement: the column of the queen in each row so far, the latest first.
type queen struct {
	column int
	before *queen
}

func safe(column int, q *queen) bool {
	for rows := 1; q != nil; q, rows = q.before, rows+1 {
		if column == q.column || column == q.column+rows || column == q.column-rows {
			return false
		}
	}
	return true
}

func extend(size int, placements []*queen) []*queen {
	var extended []*queen
	for _, placement := range placements {
		for column := 0; column < size; column++ {
			if safe(column, placement) {
				extended = append(extended, &queen{column, placement})
			}
		}
	}
	return extended
}

func main() {
	size, _ := strconv.Atoi(os.Args[1])
	placements := []*queen{nil}
	for row := 0; row < size; row++ {
		placements = extend(size, placements)
	}
	fmt.Println(len(placements))
}
