// Particles: drop particles under gravity, bouncing each off the floor.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const steps = 1000

type particle struct {
	x, y, z, vx, vy, vz float64
}

var state uint64 = 42

// SplitMix64.
func next() uint64 {
	state += 0x9e3779b97f4a7c15
	z := state
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func speed(bits uint64) float64 {
	return (float64(bits&255) - 128) / 16
}

func main() {
	n, _ := strconv.Atoi(os.Args[1])
	particles := make([]particle, n)
	for i := range particles {
		r := next()
		particles[i] = particle{
			float64(r & 1023), float64(r >> 10 & 1023), float64(r >> 20 & 1023),
			speed(r >> 30), speed(r >> 38), speed(r >> 46),
		}
	}

	for range steps {
		for i := range particles {
			p := &particles[i]
			p.vy -= 0.0625
			p.x += p.vx
			p.y += p.vy
			p.z += p.vz
			if p.y < 0 {
				p.y = -p.y
				p.vy = -p.vy
			}
		}
	}

	var places, speeds int64
	for _, p := range particles {
		places += int64(p.x*16) + int64(p.y*16) + int64(p.z*16)
		speeds += int64(p.vx*16) + int64(p.vy*16) + int64(p.vz*16)
	}
	fmt.Println(places, speeds)
}
