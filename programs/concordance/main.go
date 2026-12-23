// Concordance: list the words of a text in alphabetical order, each with the lines it is on.
package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"strings"
	"unicode/utf8"
)

// Go has no sorted map, so the program has one of its own, an AVL tree, a nil
// pointer standing for an empty one.
type node struct {
	left, right *node
	word        string
	lines       []int
	height      int
}

func (t *node) depth() int {
	if t == nil {
		return 0
	}
	return t.height
}

func (t *node) setHeight() {
	t.height = 1 + max(t.left.depth(), t.right.depth())
}

func (t *node) rotateLeft() *node {
	right := t.right
	t.right, right.left = right.left, t
	t.setHeight()
	right.setHeight()
	return right
}

func (t *node) rotateRight() *node {
	left := t.left
	t.left, left.right = left.right, t
	t.setHeight()
	left.setHeight()
	return left
}

// balance restores the balance of a node whose sides differ in height by two
// at most.
func (t *node) balance() *node {
	switch {
	case t.left.depth() > t.right.depth()+1:
		if t.left.left.depth() < t.left.right.depth() {
			t.left = t.left.rotateLeft()
		}
		return t.rotateRight()
	case t.right.depth() > t.left.depth()+1:
		if t.right.right.depth() < t.right.left.depth() {
			t.right = t.right.rotateRight()
		}
		return t.rotateLeft()
	}
	t.setHeight()
	return t
}

// add adds the line to the word's, unless it is the last of them already.
func (t *node) add(word string, line int) *node {
	if t == nil {
		return &node{word: word, lines: []int{line}, height: 1}
	}
	switch order := strings.Compare(word, t.word); {
	case order < 0:
		t.left = t.left.add(word, line)
	case order > 0:
		t.right = t.right.add(word, line)
	default:
		if t.lines[len(t.lines)-1] != line {
			t.lines = append(t.lines, line)
		}
		return t
	}
	return t.balance()
}

// each calls visit with each word and its lines, in order.
func (t *node) each(visit func(word string, lines []int)) {
	if t == nil {
		return
	}
	t.left.each(visit)
	visit(t.word, t.lines)
	t.right.each(visit)
}

// countRange counts the words from low up to but not including high.
func (t *node) countRange(low, high string) int {
	switch {
	case t == nil:
		return 0
	case t.word < low:
		return t.right.countRange(low, high)
	case t.word >= high:
		return t.left.countRange(low, high)
	}
	return t.left.countRange(low, high) + 1 + t.right.countRange(low, high)
}

// A word is a run of letters, and any character past ASCII is one.
func notInWord(r rune) bool {
	return r < utf8.RuneSelf && (r < 'a' || r > 'z')
}

// lower folds ASCII letters only.
func lower(r rune) rune {
	if 'A' <= r && r <= 'Z' {
		return r + 'a' - 'A'
	}
	return r
}

func main() {
	var index *node
	text := bufio.NewScanner(os.Stdin)
	for line := 1; text.Scan(); line++ {
		for word := range strings.FieldsFuncSeq(strings.Map(lower, text.Text()), notInWord) {
			index = index.add(word, line)
		}
	}
	if err := text.Err(); err != nil {
		log.Fatal(err)
	}

	out := bufio.NewWriter(os.Stdout)
	defer out.Flush()
	index.each(func(word string, lines []int) {
		fmt.Fprint(out, word)
		for _, line := range lines {
			fmt.Fprint(out, " ", line)
		}
		fmt.Fprintln(out)
	})

	most, start := 0, ""
	for a := 'a'; a <= 'z'; a++ {
		for b := 'a'; b <= 'z'; b++ {
			low, high := string([]rune{a, b}), string([]rune{a, b + 1})
			if count := index.countRange(low, high); count > most {
				most, start = count, low
			}
		}
	}
	fmt.Fprintf(out, "most start with %s: %d\n", start, most)
}
