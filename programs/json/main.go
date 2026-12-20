// Json: parse a JSON document again and again into a tree of values.
package main

import (
	"bytes"
	"fmt"
	"io"
	"log"
	"os"
	"strconv"
)

// A Value is nil, a bool, an int, a string, a []Value or a []Member.
type Value any

type Member struct {
	Name  string
	Value Value
}

type parser struct {
	text []byte
	at   int
}

func fail() {
	log.Fatal("malformed JSON")
}

// peek returns the next byte that is not a space, 0 at the end.
func (p *parser) peek() byte {
	for p.at < len(p.text) {
		switch p.text[p.at] {
		case ' ', '\n', '\r', '\t':
			p.at++
		default:
			return p.text[p.at]
		}
	}
	return 0
}

func (p *parser) accept(b byte) bool {
	if p.peek() != b {
		return false
	}
	p.at++
	return true
}

func (p *parser) expect(b byte) {
	if !p.accept(b) {
		fail()
	}
}

func (p *parser) literal(word string, value Value) Value {
	if !bytes.HasPrefix(p.text[p.at:], []byte(word)) {
		fail()
	}
	p.at += len(word)
	return value
}

func (p *parser) string() string {
	p.expect('"')
	start := p.at
	for p.at < len(p.text) && p.text[p.at] != '"' {
		p.at++
	}
	p.expect('"')
	return string(p.text[start : p.at-1])
}

func (p *parser) value() Value {
	switch p.peek() {
	case 'n':
		return p.literal("null", nil)
	case 't':
		return p.literal("true", true)
	case 'f':
		return p.literal("false", false)
	case '"':
		return p.string()
	case '[':
		p.at++
		var items []Value
		if p.peek() != ']' {
			for {
				items = append(items, p.value())
				if !p.accept(',') {
					break
				}
			}
		}
		p.expect(']')
		return items
	case '{':
		p.at++
		var members []Member
		if p.peek() != '}' {
			for {
				name := p.string()
				p.expect(':')
				members = append(members, Member{name, p.value()})
				if !p.accept(',') {
					break
				}
			}
		}
		p.expect('}')
		return members
	}
	start := p.at
	for p.at < len(p.text) && (p.text[p.at] == '-' || '0' <= p.text[p.at] && p.text[p.at] <= '9') {
		p.at++
	}
	number, err := strconv.Atoi(string(p.text[start:p.at]))
	if err != nil {
		fail()
	}
	return number
}

func parse(text []byte) Value {
	p := parser{text: text}
	value := p.value()
	if p.peek() != 0 {
		fail()
	}
	return value
}

type totals struct {
	values, bytes, sum int
}

// add counts a value and everything in it: the bytes of each string and name, and each number.
func (t *totals) add(value Value) {
	t.values++
	switch value := value.(type) {
	case int:
		t.sum += value
	case string:
		t.bytes += len(value)
	case []Value:
		for _, item := range value {
			t.add(item)
		}
	case []Member:
		for _, member := range value {
			t.bytes += len(member.Name)
			t.add(member.Value)
		}
	}
}

func main() {
	runs := 1
	if len(os.Args) > 1 {
		runs, _ = strconv.Atoi(os.Args[1])
	}
	document, err := io.ReadAll(os.Stdin)
	if err != nil {
		log.Fatal(err)
	}
	var t totals
	for run := range runs {
		t.add(parse(fmt.Appendf(nil, "[%d,%s]", run, document)))
	}
	fmt.Println(t.values, t.bytes, t.sum)
}
