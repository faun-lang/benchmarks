// Word frequency: count the words of a text, and print the twenty most frequent.
package main

import (
	"bytes"
	"cmp"
	"fmt"
	"io"
	"log"
	"os"
	"slices"
	"unicode/utf8"
)

// A word is a run of letters, and any character past ASCII is one.
func notInWord(r rune) bool {
	return r < utf8.RuneSelf && (r < 'a' || r > 'z')
}

// lower ignores case past ASCII, as every language's program does.
func lower(r rune) rune {
	if 'A' <= r && r <= 'Z' {
		return r + 'a' - 'A'
	}
	return r
}

func main() {
	text, err := io.ReadAll(os.Stdin)
	if err != nil {
		log.Fatal(err)
	}

	counts := make(map[string]int)
	for word := range bytes.FieldsFuncSeq(bytes.Map(lower, text), notInWord) {
		counts[string(word)]++
	}

	type entry struct {
		word  string
		count int
	}
	var entries []entry
	for word, count := range counts {
		entries = append(entries, entry{word, count})
	}
	slices.SortFunc(entries, func(a, b entry) int {
		return cmp.Or(cmp.Compare(b.count, a.count), cmp.Compare(a.word, b.word))
	})
	fmt.Println(len(entries), "words")
	for _, e := range entries[:min(20, len(entries))] {
		fmt.Printf("%d\t%s\n", e.count, e.word)
	}
}
