// Game of Life: run a pattern for some generations, and print the last.
package main

import (
	"bufio"
	"log"
	"os"
	"strconv"
)

type Grid struct {
	width, height int
	cells         []bool // a row after another
}

// isAlive says whether there is life at a place, which may be past an edge.
func (g *Grid) isAlive(x, y int) bool {
	return g.cells[y%g.height*g.width+x%g.width]
}

func (g *Grid) neighbours(x, y int) int {
	left, above := x+g.width-1, y+g.height-1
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

// step writes the generation after this one into next, a grid of the same size.
func (g *Grid) step(next *Grid) {
	for y := range g.height {
		for x := range g.width {
			count := g.neighbours(x, y)
			next.cells[y*g.width+x] = count == 3 || count == 2 && g.isAlive(x, y)
		}
	}
}

func (g *Grid) print() {
	output := bufio.NewWriter(os.Stdout)
	defer output.Flush()
	for y := range g.height {
		for x := range g.width {
			if g.isAlive(x, y) {
				output.WriteByte('#')
			} else {
				output.WriteByte('.')
			}
		}
		output.WriteByte('\n')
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
		grid.width = len(lines.Text())
		grid.height++
		for _, cell := range lines.Text() {
			grid.cells = append(grid.cells, cell == '#')
		}
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}
	next := Grid{grid.width, grid.height, make([]bool, len(grid.cells))}
	for range generations {
		grid.step(&next)
		grid, next = next, grid
	}
	grid.print()
}
