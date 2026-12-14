// Sieve: count the primes up to 5000 with the sieve of Eratosthenes, as many times as asked.
// A Go translation of Are We Fast Yet's benchmarks/C++/src/sieve.h (MIT), changed to take its number of iterations as an argument.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const numFlags = 5000

func sieve(flags []bool, size int) int {
	primeCount := 0
	for i := 2; i <= size; i++ {
		if flags[i-1] {
			primeCount++
			for k := i + i; k <= size; k += i {
				flags[k-1] = false
			}
		}
	}
	return primeCount
}

func benchmark() int {
	var flags [numFlags]bool
	for i := range flags {
		flags[i] = true
	}
	return sieve(flags[:], numFlags)
}

func verifyResult(result int) bool {
	return result == 669
}

func main() {
	iterations := 0
	if len(os.Args) > 1 {
		iterations, _ = strconv.Atoi(os.Args[1])
	}
	if iterations <= 0 {
		fmt.Fprintln(os.Stderr, "usage: sieve ITERATIONS")
		os.Exit(2)
	}
	total := 0
	for range iterations {
		result := benchmark()
		if !verifyResult(result) {
			fmt.Println("Benchmark failed with incorrect result")
			os.Exit(1)
		}
		total += result
	}
	fmt.Printf("ok\n%d\n", total)
}
