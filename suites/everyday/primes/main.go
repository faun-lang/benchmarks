// Primes: count the primes below a limit with the sieve of Eratosthenes.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
)

func sieve(limit int) []bool {
	prime := make([]bool, limit)
	for n := 2; n < limit; n++ {
		prime[n] = true
	}
	for n := 2; n*n < limit; n++ {
		if prime[n] {
			for multiple := n * n; multiple < limit; multiple += n {
				prime[multiple] = false
			}
		}
	}
	return prime
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: primes LIMIT")
	}
	limit, err := strconv.Atoi(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	count := 0
	for _, prime := range sieve(limit) {
		if prime {
			count++
		}
	}
	fmt.Printf("%d primes below %d\n", count, limit)
}
