package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"strconv"
)

func fizzbuzz(n int) string {
	switch {
	case n%15 == 0:
		return "FizzBuzz"
	case n%3 == 0:
		return "Fizz"
	case n%5 == 0:
		return "Buzz"
	}
	return strconv.Itoa(n)
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: fizzbuzz LAST")
	}
	last, err := strconv.Atoi(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	output := bufio.NewWriter(os.Stdout)
	for n := 1; n <= last; n++ {
		fmt.Fprintln(output, fizzbuzz(n))
	}
	if err := output.Flush(); err != nil {
		log.Fatal(err)
	}
}
