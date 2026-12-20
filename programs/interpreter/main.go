// Interpreter: parse a small Lisp into trees, and walk them to run it.
package main

import (
	"fmt"
	"io"
	"log"
	"os"
	"slices"
	"strconv"
	"strings"
)

type Kind int

const (
	Number Kind = iota
	Argument
	If
	Add
	Subtract
	Multiply
	Remainder
	Less
	Call
)

var operators = map[string]Kind{
	"if": If, "+": Add, "-": Subtract, "*": Multiply, "%": Remainder, "<": Less,
}

type Expr struct {
	kind   Kind
	number uint64  // a number's value
	index  int     // which argument, or which function is called
	parts  []*Expr // an operator's operands, or a call's arguments
}

type Parser struct {
	tokens    []string
	functions []string
}

func newParser(source string) *Parser {
	spaced := strings.NewReplacer("(", " ( ", ")", " ) ").Replace(source)
	return &Parser{tokens: strings.Fields(spaced)}
}

func (p *Parser) peek() string {
	if len(p.tokens) == 0 {
		log.Fatal("unexpected end")
	}
	return p.tokens[0]
}

func (p *Parser) next() string {
	token := p.peek()
	p.tokens = p.tokens[1:]
	return token
}

func (p *Parser) expect(wanted string) {
	if token := p.next(); token != wanted {
		log.Fatalf("unexpected token: %s", token)
	}
}

// program returns the bodies of every function defined, in order.
func (p *Parser) program() []*Expr {
	var bodies []*Expr
	for len(p.tokens) > 0 {
		bodies = append(bodies, p.definition())
	}
	return bodies
}

func (p *Parser) definition() *Expr {
	p.expect("(")
	p.expect("def")
	p.functions = append(p.functions, p.next())
	p.expect("(")
	var parameters []string
	for p.peek() != ")" {
		parameters = append(parameters, p.next())
	}
	p.expect(")")
	body := p.expr(parameters)
	p.expect(")")
	return body
}

func (p *Parser) expr(parameters []string) *Expr {
	token := p.next()
	if token != "(" {
		if number, err := strconv.ParseUint(token, 10, 64); err == nil {
			return &Expr{kind: Number, number: number}
		}
		return &Expr{kind: Argument, index: find(parameters, token)}
	}
	head := p.next()
	var parts []*Expr
	for p.peek() != ")" {
		parts = append(parts, p.expr(parameters))
	}
	p.expect(")")
	kind, ok := operators[head]
	if !ok {
		return &Expr{kind: Call, index: find(p.functions, head), parts: parts}
	}
	if kind == If && len(parts) != 3 || kind != If && len(parts) != 2 {
		log.Fatal("wrong number of operands")
	}
	return &Expr{kind: kind, parts: parts}
}

func find(names []string, name string) int {
	index := slices.Index(names, name)
	if index < 0 {
		log.Fatalf("unknown name: %s", name)
	}
	return index
}

func evaluate(expr *Expr, arguments []uint64, bodies []*Expr) uint64 {
	switch expr.kind {
	case Number:
		return expr.number
	case Argument:
		return arguments[expr.index]
	case If:
		if evaluate(expr.parts[0], arguments, bodies) != 0 {
			return evaluate(expr.parts[1], arguments, bodies)
		}
		return evaluate(expr.parts[2], arguments, bodies)
	case Call:
		values := make([]uint64, len(expr.parts))
		for i, part := range expr.parts {
			values[i] = evaluate(part, arguments, bodies)
		}
		return evaluate(bodies[expr.index], values, bodies)
	}
	a := evaluate(expr.parts[0], arguments, bodies)
	b := evaluate(expr.parts[1], arguments, bodies)
	switch expr.kind {
	case Add:
		return a + b
	case Subtract:
		return a - b
	case Multiply:
		return a * b
	case Remainder:
		return a % b
	case Less:
		if a < b {
			return 1
		}
		return 0
	}
	panic("unknown kind of expression")
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: interpreter N < PROGRAM")
	}
	n, err := strconv.ParseUint(os.Args[1], 10, 64)
	if err != nil {
		log.Fatal(err)
	}
	source, err := io.ReadAll(os.Stdin)
	if err != nil {
		log.Fatal(err)
	}
	bodies := newParser(string(source)).program()
	if len(bodies) == 0 {
		log.Fatal("no functions")
	}
	fmt.Println(evaluate(bodies[len(bodies)-1], []uint64{n}, bodies))
}
