// Dynamic dispatch: send numbers through stages known only at run time.
package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"strconv"
)

type Stage interface {
	Apply(value uint64) uint64
}

type (
	Add       uint64
	Multiply  uint64
	Xor       uint64
	Remainder uint64
)

func (n Add) Apply(value uint64) uint64       { return value + uint64(n) }
func (n Multiply) Apply(value uint64) uint64  { return value * uint64(n) }
func (n Xor) Apply(value uint64) uint64       { return value ^ uint64(n) }
func (n Remainder) Apply(value uint64) uint64 { return value % uint64(n) }

func parse(line string) (Stage, error) {
	var name string
	var n uint64
	if _, err := fmt.Sscanf(line, "%s %d", &name, &n); err != nil {
		return nil, err
	}
	switch name {
	case "add":
		return Add(n), nil
	case "multiply":
		return Multiply(n), nil
	case "xor":
		return Xor(n), nil
	case "remainder":
		return Remainder(n), nil
	}
	return nil, fmt.Errorf("unknown stage: %s", name)
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: dynamic-dispatch COUNT < STAGES")
	}
	count, err := strconv.ParseUint(os.Args[1], 10, 64)
	if err != nil {
		log.Fatal(err)
	}
	var stages []Stage
	lines := bufio.NewScanner(os.Stdin)
	for lines.Scan() {
		stage, err := parse(lines.Text())
		if err != nil {
			log.Fatal(err)
		}
		stages = append(stages, stage)
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}

	var sum uint64
	for number := range count {
		value := number
		for _, stage := range stages {
			value = stage.Apply(value)
		}
		sum += value
	}
	fmt.Println(sum)
}
