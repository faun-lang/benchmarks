// Run-length encoding: write each run of a letter as the letter and a count.
package main

import (
	"bufio"
	"log"
	"os"
	"strconv"
)

func encode(line string) string {
	var encoded []byte
	for start := 0; start < len(line); {
		end := start + 1
		for end < len(line) && line[end] == line[start] {
			end++
		}
		encoded = append(encoded, line[start])
		encoded = strconv.AppendInt(encoded, int64(end-start), 10)
		start = end
	}
	return string(encoded)
}

func main() {
	output := bufio.NewWriter(os.Stdout)
	lines := bufio.NewScanner(os.Stdin)
	for lines.Scan() {
		output.WriteString(encode(lines.Text()))
		output.WriteByte('\n')
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}
	if err := output.Flush(); err != nil {
		log.Fatal(err)
	}
}
