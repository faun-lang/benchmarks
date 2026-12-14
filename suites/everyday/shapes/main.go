// Shapes: add up the areas of the shapes described, a line each.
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

type Shape interface {
	Area() uint64
}

type (
	Square    struct{ side uint64 }
	Rectangle struct{ width, height uint64 }
	Triangle  struct{ base, height uint64 }
)

func (s Square) Area() uint64    { return s.side * s.side }
func (r Rectangle) Area() uint64 { return r.width * r.height }
func (t Triangle) Area() uint64  { return t.base * t.height / 2 }

var errMalformed = errors.New("malformed shape")

func parse(line string) (Shape, error) {
	name, rest, _ := strings.Cut(line, " ")
	var sizes []uint64
	for _, word := range strings.Split(rest, " ") {
		size, err := strconv.ParseUint(word, 10, 64)
		if err != nil {
			return nil, errMalformed
		}
		sizes = append(sizes, size)
	}
	switch {
	case name == "square" && len(sizes) == 1:
		return Square{sizes[0]}, nil
	case name == "rectangle" && len(sizes) == 2:
		return Rectangle{sizes[0], sizes[1]}, nil
	case name == "triangle" && len(sizes) == 2:
		return Triangle{sizes[0], sizes[1]}, nil
	}
	return nil, errMalformed
}

func main() {
	var total, bad uint64
	lines := bufio.NewScanner(os.Stdin)
	for lines.Scan() {
		shape, err := parse(lines.Text())
		if err != nil {
			bad++
			continue
		}
		total += shape.Area()
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}
	fmt.Printf("total area %d\nbad lines %d\n", total, bad)
}
