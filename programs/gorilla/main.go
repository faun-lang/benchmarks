// Gorilla: compress generated time series by delta-of-delta and XOR into bits, decompress it, and check the round trip.
package main

import (
	"fmt"
	"math"
	"math/bits"
	"os"
	"slices"
	"strconv"
)

func nextRandom(state *uint64) uint64 {
	*state += 0x9e3779b97f4a7c15
	z := *state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

// Bits are written into 64-bit words, most significant first.
type Bits struct {
	words  []uint64
	length int
}

func (b *Bits) put(value uint64, width int) {
	free := 64 - b.length%64
	if free == 64 {
		b.words = append(b.words, 0)
	}
	last := len(b.words) - 1
	if width <= free {
		b.words[last] |= value << (free - width)
	} else {
		b.words[last] |= value >> (width - free)
		b.words = append(b.words, value<<(64-(width-free)))
	}
	b.length += width
}

// putDelta writes a delta of delta between -63 and 64 in 7 bits, up to 256 in 9, up to 2048 in 12, and any other in 32.
func (b *Bits) putDelta(d int64) {
	switch {
	case d == 0:
		b.put(0, 1)
	case d >= -63 && d <= 64:
		b.put(2, 2)
		b.put(uint64(d)&0x7f, 7)
	case d >= -255 && d <= 256:
		b.put(6, 3)
		b.put(uint64(d)&0x1ff, 9)
	case d >= -2047 && d <= 2048:
		b.put(14, 4)
		b.put(uint64(d)&0xfff, 12)
	default:
		b.put(15, 4)
		b.put(uint64(d)&0xffffffff, 32)
	}
}

// Window is the window of meaningful bits the last value wrote, as its leading and trailing zeros.
type Window struct {
	leading, trailing int
}

func (b *Bits) putXor(x uint64, window *Window) {
	if x == 0 {
		b.put(0, 1)
		return
	}
	leading := min(bits.LeadingZeros64(x), 31)
	trailing := bits.TrailingZeros64(x)
	if leading >= window.leading && trailing >= window.trailing {
		b.put(2, 2)
	} else {
		b.put(3, 2)
		b.put(uint64(leading), 5)
		b.put(uint64(64-leading-trailing)%64, 6)
		*window = Window{leading, trailing}
	}
	b.put(x>>window.trailing, 64-window.leading-window.trailing)
}

type Reader struct {
	words    []uint64
	position int
}

func (r *Reader) get(width int) uint64 {
	offset := r.position % 64
	free := 64 - offset
	index := r.position / 64
	r.position += width
	word := r.words[index] << offset
	if width <= free {
		return word >> (64 - width)
	}
	rest := width - free
	return word>>offset<<rest | r.words[index+1]>>(64-rest)
}

func (r *Reader) getSigned(width int) int64 {
	field := int64(r.get(width))
	if field > 1<<(width-1) {
		return field - 1<<width
	}
	return field
}

func (r *Reader) getDelta() int64 {
	switch {
	case r.get(1) == 0:
		return 0
	case r.get(1) == 0:
		return r.getSigned(7)
	case r.get(1) == 0:
		return r.getSigned(9)
	case r.get(1) == 0:
		return r.getSigned(12)
	default:
		return r.getSigned(32)
	}
}

func (r *Reader) getXor(window *Window) uint64 {
	if r.get(1) == 0 {
		return 0
	}
	if r.get(1) == 1 {
		leading := int(r.get(5))
		length := int(r.get(6))
		if length == 0 {
			length = 64
		}
		*window = Window{leading, 64 - leading - length}
	}
	return r.get(64-window.leading-window.trailing) << window.trailing
}

func compress(times []int64, values []float64) Bits {
	var b Bits
	b.put(uint64(times[0]), 64)
	b.put(math.Float64bits(values[0]), 64)
	var delta int64
	window := Window{64, 64}
	for i := 1; i < len(times); i++ {
		next := times[i] - times[i-1]
		b.putDelta(next - delta)
		delta = next
		b.putXor(math.Float64bits(values[i])^math.Float64bits(values[i-1]), &window)
	}
	return b
}

func decompress(words []uint64, n int) ([]int64, []float64) {
	r := Reader{words: words}
	times := make([]int64, n)
	values := make([]float64, n)
	times[0] = int64(r.get(64))
	value := r.get(64)
	values[0] = math.Float64frombits(value)
	var delta int64
	var window Window
	for i := 1; i < n; i++ {
		delta += r.getDelta()
		times[i] = times[i-1] + delta
		value ^= r.getXor(&window)
		values[i] = math.Float64frombits(value)
	}
	return times, values
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	var state uint64
	time, eighths := int64(1_700_000_000), int64(80_000)
	times := make([]int64, n)
	values := make([]float64, n)
	for i := range n {
		r := nextRandom(&state)
		switch {
		case r%16 < 12:
			time += 60
		case r%16 < 15:
			time += 40 + int64(r/16%41)
		default:
			time += 60 + int64(r/16%4000)
		}
		s := nextRandom(&state)
		if s%4 != 0 {
			eighths += int64(s/4%33) - 16
		}
		times[i] = time
		values[i] = float64(eighths) / 8
	}

	b := compress(times, values)
	restoredTimes, restoredValues := decompress(b.words, n)
	if !slices.Equal(restoredTimes, times) || !slices.Equal(restoredValues, values) {
		panic("the round trip changed the samples")
	}
	var checksum uint64
	for i, time := range restoredTimes {
		checksum += uint64(time) ^ math.Float64bits(restoredValues[i])
	}
	fmt.Printf("%d\n%d\n", b.length, checksum)
}
