// Game of Life: run a pattern for some generations, and print the last.
package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"strconv"
)

type Grid [][]bool

// isAlive says whether there is life at a place, which may be past an edge.
func (g Grid) isAlive(x, y int) bool {
	row := g[y%len(g)]
	return row[x%len(row)]
}

func (g Grid) neighbours(x, y int) int {
	left, above := x+len(g[y])-1, y+len(g)-1
	count := 0
	for dy := range 3 {
		for dx := range 3 {
			if (dx != 1 || dy != 1) && g.isAlive(left+dx, above+dy) {
				count++
			}
		}
	}
	return count
}

func (g Grid) next() Grid {
	next := make(Grid, len(g))
	for y, row := range g {
		next[y] = make([]bool, len(row))
		for x, cell := range row {
			neighbours := g.neighbours(x, y)
			next[y][x] = neighbours == 3 || cell && neighbours == 2
		}
	}
	return next
}

func (g Grid) print() {
	for _, row := range g {
		line := make([]byte, len(row))
		for x, cell := range row {
			line[x] = '.'
			if cell {
				line[x] = '#'
			}
		}
		fmt.Println(string(line))
	}
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: game-of-life GENERATIONS < PATTERN")
	}
	generations, err := strconv.Atoi(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	var grid Grid
	lines := bufio.NewScanner(os.Stdin)
	for lines.Scan() {
		row := make([]bool, len(lines.Text()))
		for x, cell := range lines.Text() {
			row[x] = cell == '#'
		}
		grid = append(grid, row)
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}
	for range generations {
		grid = grid.next()
	}
	grid.print()
}
