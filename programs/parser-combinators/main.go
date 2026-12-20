// Parser combinators: work out lines of arithmetic with a parser built from combinators.
package main

import (
	"bufio"
	"fmt"
	"os"
	"strconv"
	"strings"
)

type Binding struct {
	name  string
	value int64
}

type Input struct {
	rest     string
	bindings []Binding
}

type Mark struct {
	rest  string
	bound int
}

func (input *Input) mark() Mark { return Mark{input.rest, len(input.bindings)} }

func (input *Input) reset(mark Mark) {
	input.rest = mark.rest
	input.bindings = input.bindings[:mark.bound]
}

func (input *Input) skipSpaces() { input.rest = strings.TrimLeft(input.rest, " ") }

// A Parser takes what it matches from the start of the input and returns its
// value, and false if it fails.
type Parser[T any] func(*Input) (T, bool)

func token(word string) Parser[string] {
	return func(input *Input) (string, bool) {
		input.skipSpaces()
		rest, found := strings.CutPrefix(input.rest, word)
		input.rest = rest
		return word, found
	}
}

func span(test func(byte) bool) Parser[string] {
	return func(input *Input) (string, bool) {
		input.skipSpaces()
		length := 0
		for length < len(input.rest) && test(input.rest[length]) {
			length++
		}
		found := input.rest[:length]
		input.rest = input.rest[length:]
		return found, length > 0
	}
}

func number() Parser[int64] {
	digits := span(func(c byte) bool { return c >= '0' && c <= '9' })
	return func(input *Input) (int64, bool) {
		found, ok := digits(input)
		if !ok {
			return 0, false
		}
		value, err := strconv.ParseInt(found, 10, 64)
		return value, err == nil
	}
}

func name() Parser[string] { return span(func(c byte) bool { return c >= 'a' && c <= 'z' }) }

// One parser then another, keeping the first's result, the second's, or both.
func left[A, B any](first Parser[A], second Parser[B]) Parser[A] {
	return func(input *Input) (A, bool) {
		value, ok := first(input)
		if !ok {
			return value, false
		}
		_, ok = second(input)
		return value, ok
	}
}

func right[A, B any](first Parser[A], second Parser[B]) Parser[B] {
	return func(input *Input) (B, bool) {
		if _, ok := first(input); !ok {
			var none B
			return none, false
		}
		return second(input)
	}
}

type Pair[A, B any] struct {
	first  A
	second B
}

func pair[A, B any](first Parser[A], second Parser[B]) Parser[Pair[A, B]] {
	return func(input *Input) (Pair[A, B], bool) {
		var both Pair[A, B]
		var ok bool
		if both.first, ok = first(input); !ok {
			return both, false
		}
		both.second, ok = second(input)
		return both, ok
	}
}

func choice[T any](first, second Parser[T]) Parser[T] {
	return func(input *Input) (T, bool) {
		start := input.mark()
		if value, ok := first(input); ok {
			return value, true
		}
		input.reset(start)
		return second(input)
	}
}

func many[T any](repeated Parser[T]) Parser[[]T] {
	return func(input *Input) ([]T, bool) {
		var values []T
		for {
			start := input.mark()
			value, ok := repeated(input)
			if !ok {
				input.reset(start)
				return values, true
			}
			values = append(values, value)
		}
	}
}

func mapped[A, B any](parser Parser[A], function func(A) B) Parser[B] {
	return func(input *Input) (B, bool) {
		value, ok := parser(input)
		if !ok {
			var none B
			return none, false
		}
		return function(value), true
	}
}

type Operation func(a, b int64) int64

// One or more operands with an operator between each two, worked out from
// the left, as Parsec's chainl1.
func chain(operand Parser[int64], operation Parser[Operation]) Parser[int64] {
	next := pair(operation, operand)
	return func(input *Input) (int64, bool) {
		value, ok := operand(input)
		if !ok {
			return 0, false
		}
		for {
			start := input.mark()
			step, ok := next(input)
			if !ok {
				input.reset(start)
				return value, true
			}
			value = step.first(value, step.second)
		}
	}
}

// The value bound to the name that name parses.
func lookup(name Parser[string]) Parser[int64] {
	return func(input *Input) (int64, bool) {
		found, ok := name(input)
		if !ok {
			return 0, false
		}
		for i := len(input.bindings) - 1; i >= 0; i-- {
			if input.bindings[i].name == found {
				return input.bindings[i].value, true
			}
		}
		return 0, false
	}
}

// Binds the name that named parses to its value, for the rest of the line.
func bind(named Parser[Pair[string, int64]]) Parser[int64] {
	return func(input *Input) (int64, bool) {
		binding, ok := named(input)
		if ok {
			input.bindings = append(input.bindings, Binding{binding.first, binding.second})
		}
		return binding.second, ok
	}
}

func operation(symbol string, function Operation) Parser[Operation] {
	return mapped(token(symbol), func(string) Operation { return function })
}

func end(input *Input) (bool, bool) {
	input.skipSpaces()
	return true, input.rest == ""
}

func main() {
	// Assigned below, once the parsers that refer to it are made.
	var expression Parser[int64]
	parenthesized := func(input *Input) (int64, bool) { return expression(input) }
	factor := choice(number(), choice(lookup(name()), right(token("("), left(parenthesized, token(")")))))
	term := chain(factor, operation("*", func(a, b int64) int64 { return a * b }))
	expression = chain(term, choice(
		operation("+", func(a, b int64) int64 { return a + b }),
		operation("-", func(a, b int64) int64 { return a - b })))
	definition := bind(left(pair(right(token("let"), name()), right(token("="), expression)), token(";")))
	line := right(many(definition), left(expression, end))

	lines := bufio.NewScanner(os.Stdin)
	var count, wrong, total int64
	var input Input
	for lines.Scan() {
		input.rest = lines.Text()
		input.bindings = input.bindings[:0]
		count++
		if value, ok := line(&input); ok {
			total += value
		} else {
			wrong++
		}
	}
	fmt.Printf("lines %d\nwrong %d\ntotal %d\n", count, wrong, total)
}
