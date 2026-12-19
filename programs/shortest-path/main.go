// Shortest path: count the steps across a maze of `#` walls and `.` floor.
package main

import (
	"bytes"
	"fmt"
	"io"
	"log"
	"os"
)

// walk returns how many steps there are from start to goal. A place is its
// offset in the maze's text, and the one below it is stride further on.
func walk(maze []byte, stride, start, goal int) (int, bool) {
	reached := []int{start}
	maze[start] = '#'
	for steps := 0; len(reached) > 0; steps++ {
		var next []int
		for _, at := range reached {
			if at == goal {
				return steps, true
			}
			for _, to := range [4]int{at - 1, at + 1, at - stride, at + stride} {
				if maze[to] == '.' {
					maze[to] = '#'
					next = append(next, to)
				}
			}
		}
		reached = next
	}
	return 0, false
}

func main() {
	maze, err := io.ReadAll(os.Stdin)
	if err != nil {
		log.Fatal(err)
	}
	// The edges are wall, so the corners to walk between are one place in.
	stride := bytes.IndexByte(maze, '\n') + 1
	if steps, found := walk(maze, stride, stride+1, len(maze)-stride-3); found {
		fmt.Println(steps, "steps")
	} else {
		fmt.Println("no way through")
	}
}
