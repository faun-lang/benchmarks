// Reverse-complement: write each DNA record as its strand's other half, back to front.
package main

import (
	"bufio"
	"log"
	"os"
	"slices"
	"strings"
)

func complements() [256]byte {
	codes, others := "ACGTUMRWSYKVHDBN", "TGCAAKYWSRMBDHVN"
	lower := strings.ToLower(codes)
	var table [256]byte
	for i := range table {
		table[i] = byte(i)
	}
	for i := range len(codes) {
		table[codes[i]] = others[i]
		table[lower[i]] = others[i]
	}
	return table
}

func writeReversed(output *bufio.Writer, bases []byte, table *[256]byte) {
	slices.Reverse(bases)
	for i, base := range bases {
		bases[i] = table[base]
	}
	for line := range slices.Chunk(bases, 60) {
		output.Write(line)
		output.WriteByte('\n')
	}
}

func main() {
	table := complements()
	output := bufio.NewWriter(os.Stdout)
	lines := bufio.NewScanner(os.Stdin)
	var bases []byte
	for lines.Scan() {
		line := lines.Text()
		if strings.HasPrefix(line, ">") {
			writeReversed(output, bases, &table)
			bases = bases[:0]
			output.WriteString(line)
			output.WriteByte('\n')
		} else {
			bases = append(bases, line...)
		}
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}
	writeReversed(output, bases, &table)
	if err := output.Flush(); err != nil {
		log.Fatal(err)
	}
}
