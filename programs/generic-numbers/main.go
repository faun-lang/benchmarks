// Generic numbers: one polynomial evaluator used with integers, doubles and integers modulo a prime.
package main

import (
	"fmt"
	"os"
	"slices"
	"strconv"
)

// Number is met by a type with its own addition and multiplication. Go's
// zero value of each type is its zero.
type Number[T any] interface {
	Add(T) T
	Mul(T) T
}

type Integer uint64

func (a Integer) Add(b Integer) Integer { return a + b }
func (a Integer) Mul(b Integer) Integer { return a * b }

// Double rounds its product with float64(…), which keeps Go from fusing it
// with the addition that follows, as no other language does.
type Double float64

func (a Double) Add(b Double) Double { return a + b }
func (a Double) Mul(b Double) Double { return Double(float64(a * b)) }

const prime = 1000000007

type Modular uint64

func (a Modular) Add(b Modular) Modular { return (a + b) % prime }
func (a Modular) Mul(b Modular) Modular { return a * b % prime }

func horner[T Number[T]](coefficients []T, x T) T {
	var p T
	for _, c := range slices.Backward(coefficients) {
		p = p.Mul(x).Add(c)
	}
	return p
}

func sumAt[T Number[T]](coefficients, points []T) T {
	var sum T
	for _, x := range points {
		sum = sum.Add(horner(coefficients, x))
	}
	return sum
}

func nextRandom(state *uint64) uint64 {
	*state += 0x9e3779b97f4a7c15
	z := *state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

// evaluate returns the sum at count points of the polynomial of degree 63,
// its coefficients and then the points drawn from a fresh generator.
func evaluate[T Number[T]](count int, convert func(uint64) T) T {
	var state uint64
	coefficients := make([]T, 64)
	for i := range coefficients {
		coefficients[i] = convert(nextRandom(&state))
	}
	points := make([]T, count)
	for i := range points {
		points[i] = convert(nextRandom(&state))
	}
	return sumAt(coefficients, points)
}

func main() {
	count, _ := strconv.Atoi(os.Args[1])
	fmt.Printf("integers %d\n", evaluate(count, func(draw uint64) Integer { return Integer(draw) }))
	fmt.Printf("doubles %.9f\n", evaluate(count, func(draw uint64) Double {
		return Double(float64(draw>>11)*0x1p-53*2 - 1)
	}))
	fmt.Printf("modular %d\n", evaluate(count, func(draw uint64) Modular { return Modular(draw % prime) }))
}
