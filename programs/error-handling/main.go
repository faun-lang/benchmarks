// Errors that add up: price orders, and explain each that can't be.
package main

import (
	"bufio"
	"errors"
	"fmt"
	"os"
	"strconv"
	"strings"
)

var errMalformed = errors.New("not an order")

type NotANumberError struct{ text string }
type OutOfStockError struct{ item string }
type UnknownItemError struct{ item string }

func (e NotANumberError) Error() string  { return e.text + " is not a number" }
func (e OutOfStockError) Error() string  { return "not enough of " + e.item }
func (e UnknownItemError) Error() string { return "no such item as " + e.item }

func inStock(item string) (uint64, error) {
	switch item {
	case "apple":
		return 50, nil
	case "banana":
		return 80, nil
	case "cherry":
		return 100, nil
	}
	return 0, UnknownItemError{item}
}

func number(text string) (uint64, error) {
	number, err := strconv.ParseUint(text, 10, 64)
	if err != nil {
		return 0, NotANumberError{text}
	}
	return number, nil
}

func price(order string) (uint64, error) {
	words := strings.Split(order, " ")
	if len(words) != 3 {
		return 0, errMalformed
	}
	stock, err := inStock(words[0])
	if err != nil {
		return 0, err
	}
	quantity, err := number(words[1])
	if err != nil {
		return 0, err
	}
	each, err := number(words[2])
	if err != nil {
		return 0, err
	}
	if quantity > stock {
		return 0, OutOfStockError{words[0]}
	}
	return quantity * each, nil
}

func report(file *os.File) error {
	output := bufio.NewWriter(os.Stdout)
	orders := bufio.NewScanner(file)
	var total uint64
	for at := 1; orders.Scan(); at++ {
		price, err := price(orders.Text())
		if err != nil {
			fmt.Fprintf(output, "order %d: %v\n", at, err)
			continue
		}
		total += price
	}
	if err := orders.Err(); err != nil {
		return err
	}
	fmt.Fprintf(output, "total %d\n", total)
	return output.Flush()
}

func main() {
	path := ""
	if len(os.Args) > 1 {
		path = os.Args[1]
	}
	file, err := os.Open(path)
	if err != nil {
		fmt.Fprintf(os.Stderr, "can't open %s\n", path)
		os.Exit(1)
	}
	defer file.Close()
	if err := report(file); err != nil {
		fmt.Fprintf(os.Stderr, "can't read %s\n", path)
		os.Exit(1)
	}
}
