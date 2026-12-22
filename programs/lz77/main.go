// LZ77: compress generated log text, finding matches through a hash table, decompress it, and check the round trip.
package main

import (
	"bytes"
	"encoding/binary"
	"fmt"
	"os"
	"strconv"
)

const phrase = "GET /api/v2/frame?engine=bitters&pass=deferred&page="

func nextRandom(state *uint64) uint64 {
	*state += 0x9e3779b97f4a7c15
	z := *state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

// generate returns lines of the phrase and a digit, and now and then eight bytes of noise.
func generate(length int) []byte {
	text := make([]byte, 0, length+64)
	var state uint64
	for len(text) < length {
		r := nextRandom(&state)
		if r%4 != 0 {
			text = append(text, phrase...)
			text = append(text, byte('0'+r/4%10), '\n')
		} else {
			text = binary.LittleEndian.AppendUint64(text, r)
		}
	}
	return text[:length]
}

func hash(b []byte) uint32 {
	return binary.LittleEndian.Uint32(b) * 2654435761 >> 16
}

// putLiterals writes runs of up to 128 literal bytes, each after its length less one.
func putLiterals(out, literals []byte) []byte {
	for len(literals) > 0 {
		run := min(len(literals), 128)
		out = append(out, byte(run-1))
		out = append(out, literals[:run]...)
		literals = literals[run:]
	}
	return out
}

// compress writes a match as 128 plus its length less 4, then its distance back, low byte first.
func compress(text []byte) []byte {
	out := make([]byte, 0, len(text)+len(text)/128+1)
	last := make([]uint32, 65536)
	start, at := 0, 0
	for at+4 <= len(text) {
		h := hash(text[at:])
		candidate := int(last[h])
		last[h] = uint32(at)
		distance, length := at-candidate, 0
		if distance > 0 && distance < 65536 {
			for length < 131 && at+length < len(text) && text[candidate+length] == text[at+length] {
				length++
			}
		}
		if length < 4 {
			at++
			continue
		}
		out = putLiterals(out, text[start:at])
		out = append(out, byte(128+length-4), byte(distance), byte(distance>>8))
		at += length
		start = at
	}
	return putLiterals(out, text[start:])
}

// decompress returns the text, which is length bytes long.
func decompress(in []byte, length int) []byte {
	out := make([]byte, 0, length)
	for at := 0; at < len(in); {
		tag := int(in[at])
		if tag < 128 {
			out = append(out, in[at+1:at+tag+2]...)
			at += tag + 2
		} else {
			distance := int(in[at+1]) | int(in[at+2])<<8
			// Byte by byte, since a match may overlap what it copies.
			for range tag - 128 + 4 {
				out = append(out, out[len(out)-distance])
			}
			at += 3
		}
	}
	return out
}

func main() {
	mib, _ := strconv.Atoi(os.Args[1])
	text := generate(mib << 20)
	compressed := compress(text)
	if !bytes.Equal(decompress(compressed, len(text)), text) {
		panic("the round trip changed the text")
	}
	fmt.Println(len(compressed))
}
