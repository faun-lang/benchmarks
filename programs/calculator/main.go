// Calculator: work out lines such as `let x = 2; x * (3 + 4)`.
package main

import (
	"bufio"
	"errors"
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

var (
	errMalformed   = errors.New("malformed line")
	errUnknownName = errors.New("unknown name")
)

type parser struct {
	rest  string
	names map[string]int64
}

func (p *parser) accept(text string) bool {
	rest, found := strings.CutPrefix(strings.TrimLeft(p.rest, " "), text)
	if found {
		p.rest = rest
	}
	return found
}

func (p *parser) takeWhile(matches func(byte) bool) string {
	p.rest = strings.TrimLeft(p.rest, " ")
	end := 0
	for end < len(p.rest) && matches(p.rest[end]) {
		end++
	}
	taken := p.rest[:end]
	p.rest = p.rest[end:]
	return taken
}

func isDigit(c byte) bool  { return '0' <= c && c <= '9' }
func isLetter(c byte) bool { return 'a' <= c && c <= 'z' || 'A' <= c && c <= 'Z' }

func (p *parser) line() (int64, error) {
	for p.accept("let ") {
		name := p.takeWhile(isLetter)
		if !p.accept("=") {
			return 0, errMalformed
		}
		value, err := p.sum()
		if err != nil {
			return 0, err
		}
		if !p.accept(";") {
			return 0, errMalformed
		}
		p.names[name] = value
	}
	value, err := p.sum()
	if err == nil && p.rest != "" {
		err = errMalformed
	}
	return value, err
}

func (p *parser) sum() (int64, error) {
	total, err := p.product()
	for err == nil {
		var next int64
		switch {
		case p.accept("+"):
			next, err = p.product()
			total += next
		case p.accept("-"):
			next, err = p.product()
			total -= next
		default:
			return total, nil
		}
	}
	return 0, err
}

func (p *parser) product() (int64, error) {
	total, err := p.atom()
	for err == nil && p.accept("*") {
		var next int64
		next, err = p.atom()
		total *= next
	}
	return total, err
}

func (p *parser) atom() (int64, error) {
	if p.accept("(") {
		value, err := p.sum()
		if err == nil && !p.accept(")") {
			err = errMalformed
		}
		return value, err
	}
	if digits := p.takeWhile(isDigit); digits != "" {
		return strconv.ParseInt(digits, 10, 64)
	}
	name := p.takeWhile(isLetter)
	if name == "" {
		return 0, errMalformed
	}
	value, known := p.names[name]
	if !known {
		return 0, errUnknownName
	}
	return value, nil
}

func main() {
	output := bufio.NewWriter(os.Stdout)
	lines := bufio.NewScanner(os.Stdin)
	for lines.Scan() {
		p := parser{lines.Text(), make(map[string]int64)}
		if value, err := p.line(); err != nil {
			fmt.Fprintln(output, "error")
		} else {
			fmt.Fprintln(output, value)
		}
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}
	if err := output.Flush(); err != nil {
		log.Fatal(err)
	}
}
