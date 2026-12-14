// Pidigits: the first N digits of pi by the unbounded spigot, ten to a line.
package main

import (
	"bufio"
	"fmt"
	"math/big"
	"os"
	"strconv"
)

type spigot struct {
	num, acc, den *big.Int
}

func (s *spigot) nextTerm(k int64) {
	k2 := big.NewInt(2*k + 1)
	s.acc.Add(s.acc, new(big.Int).Lsh(s.num, 1))
	s.acc.Mul(s.acc, k2)
	s.den.Mul(s.den, k2)
	s.num.Mul(s.num, big.NewInt(k))
}

func (s *spigot) extractDigit(nth int64) int64 {
	t := new(big.Int).Mul(s.num, big.NewInt(nth))
	t.Add(t, s.acc)
	return t.Quo(t, s.den).Int64()
}

func (s *spigot) eliminateDigit(d int64) {
	s.acc.Sub(s.acc, new(big.Int).Mul(s.den, big.NewInt(d)))
	s.acc.Mul(s.acc, big.NewInt(10))
	s.num.Mul(s.num, big.NewInt(10))
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: pidigits N")
		os.Exit(2)
	}
	n, err := strconv.Atoi(os.Args[1])
	if err != nil || n < 0 {
		fmt.Fprintln(os.Stderr, "usage: pidigits N")
		os.Exit(2)
	}
	out := bufio.NewWriter(os.Stdout)
	defer out.Flush()
	s := spigot{big.NewInt(1), big.NewInt(0), big.NewInt(1)}
	line := ""
	for i, k := 0, int64(1); i < n; k++ {
		s.nextTerm(k)
		if s.num.Cmp(s.acc) > 0 {
			continue
		}
		d := s.extractDigit(3)
		if d != s.extractDigit(4) {
			continue
		}
		line += strconv.FormatInt(d, 10)
		i++
		if i%10 == 0 {
			fmt.Fprintf(out, "%s\t:%d\n", line, i)
			line = ""
		} else if i == n {
			fmt.Fprintf(out, "%-10s\t:%d\n", line, i)
		}
		s.eliminateDigit(d)
	}
}
