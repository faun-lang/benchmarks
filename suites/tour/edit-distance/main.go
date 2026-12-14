// Edit distance: how many letters to change to turn one word into another.
package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"strings"
)

func distance(from, to string) int {
	// How far the letters of from so far are from each beginning of to.
	row := make([]int, len(to)+1)
	for i := range row {
		row[i] = i
	}
	for i := range len(from) {
		corner := row[0]
		row[0]++
		for j := range len(to) {
			change := corner
			if from[i] != to[j] {
				change++
			}
			corner = row[j+1]
			row[j+1] = min(change, row[j]+1, corner+1)
		}
	}
	return row[len(to)]
}

func main() {
	output := bufio.NewWriter(os.Stdout)
	lines := bufio.NewScanner(os.Stdin)
	for lines.Scan() {
		from, to, found := strings.Cut(lines.Text(), " ")
		if !found {
			fmt.Fprintln(output, "not two words")
			continue
		}
		fmt.Fprintln(output, from, to, distance(from, to))
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}
	if err := output.Flush(); err != nil {
		log.Fatal(err)
	}
}
