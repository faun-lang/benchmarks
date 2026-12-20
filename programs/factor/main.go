// Factor: factor random numbers into primes by Pollard's rho and Miller–Rabin.
package main

import (
	"fmt"
	"math/bits"
	"os"
	"slices"
	"strconv"
)

type splitMix64 uint64

func (state *splitMix64) next() uint64 {
	*state += 0x9e3779b97f4a7c15
	z := uint64(*state)
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func power(base, exponent, m uint64) uint64 {
	result := uint64(1)
	base %= m
	for ; exponent > 0; exponent >>= 1 {
		if exponent&1 == 1 {
			result = result * base % m
		}
		base = base * base % m
	}
	return result
}

func gcd(a, b uint64) uint64 {
	for b != 0 {
		a, b = b, a%b
	}
	return a
}

// isPrime is Miller–Rabin with the bases 2, 7 and 61, exact below 2^32.
func isPrime(m uint64) bool {
	s := bits.TrailingZeros64(m - 1)
	d := (m - 1) >> s
next:
	for _, a := range []uint64{2, 7, 61} {
		if a >= m {
			continue
		}
		x := power(a, d, m)
		if x == 1 || x == m-1 {
			continue
		}
		for range s - 1 {
			x = x * x % m
			if x == m-1 {
				continue next
			}
		}
		return false
	}
	return true
}

// rho finds a divisor of the composite m other than 1 and m, by Pollard's rho with Floyd's cycle-finding.
func rho(m uint64) uint64 {
	for c := uint64(1); ; c++ {
		f := func(v uint64) uint64 { return (v*v + c) % m }
		x, y, d := uint64(2), uint64(2), uint64(1)
		for d == 1 {
			x = f(x)
			y = f(f(y))
			if x > y {
				d = gcd(x-y, m)
			} else {
				d = gcd(y-x, m)
			}
		}
		if d != m {
			return d
		}
	}
}

func factor(m uint64, primes []uint64) []uint64 {
	if m == 1 {
		return primes
	}
	if isPrime(m) {
		return append(primes, m)
	}
	d := rho(m)
	return factor(m/d, factor(d, primes))
}

func main() {
	n, _ := strconv.ParseUint(os.Args[1], 10, 64)
	var random splitMix64
	var count, largest, smallest uint64
	var primes []uint64
	for range n {
		m := random.next()>>32 | 1
		primes = primes[:0]
		// Rho does poorly on the smallest primes, so they are divided out first.
		for _, p := range []uint64{3, 5, 7} {
			for ; m%p == 0; m /= p {
				primes = append(primes, p)
			}
		}
		primes = factor(m, primes)
		count += uint64(len(primes))
		if len(primes) > 0 {
			largest += slices.Max(primes)
			smallest += slices.Min(primes)
		}
	}
	fmt.Printf("factors %d\nlargest %d\nsmallest %d\n", count, largest, smallest)
}
