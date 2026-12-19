// N-body: simulate the Sun and the four largest planets, a hundredth of a year at a time.
package main

import (
	"fmt"
	"math"
	"os"
	"strconv"
)

// A product added to another value is rounded with float64(…), which keeps
// Go from fusing the two into one instruction, as no other language does.

const (
	solarMass   = 4 * math.Pi * math.Pi
	daysPerYear = 365.24
)

type body struct {
	x, y, z, vx, vy, vz, mass float64
}

// newBody takes velocities in distance per day and masses in solar masses.
func newBody(x, y, z, vx, vy, vz, mass float64) body {
	return body{x, y, z, vx * daysPerYear, vy * daysPerYear, vz * daysPerYear, mass * solarMass}
}

func advance(bodies []body, dt float64) {
	for i := range bodies {
		a := &bodies[i]
		for j := i + 1; j < len(bodies); j++ {
			b := &bodies[j]
			dx, dy, dz := a.x-b.x, a.y-b.y, a.z-b.z
			distance := math.Sqrt(float64(dx*dx) + float64(dy*dy) + float64(dz*dz))
			magnitude := dt / (distance * distance * distance)
			a.vx -= float64(dx * b.mass * magnitude)
			a.vy -= float64(dy * b.mass * magnitude)
			a.vz -= float64(dz * b.mass * magnitude)
			b.vx += float64(dx * a.mass * magnitude)
			b.vy += float64(dy * a.mass * magnitude)
			b.vz += float64(dz * a.mass * magnitude)
		}
	}
	for i := range bodies {
		a := &bodies[i]
		a.x += float64(dt * a.vx)
		a.y += float64(dt * a.vy)
		a.z += float64(dt * a.vz)
	}
}

func energy(bodies []body) float64 {
	e := 0.0
	for i, a := range bodies {
		e += float64(0.5 * a.mass * (float64(a.vx*a.vx) + float64(a.vy*a.vy) + float64(a.vz*a.vz)))
		for _, b := range bodies[i+1:] {
			dx, dy, dz := a.x-b.x, a.y-b.y, a.z-b.z
			e -= a.mass * b.mass / math.Sqrt(float64(dx*dx)+float64(dy*dy)+float64(dz*dz))
		}
	}
	return e
}

func main() {
	steps, _ := strconv.Atoi(os.Args[1])
	bodies := []body{
		newBody(0, 0, 0, 0, 0, 0, 1), // Sun
		newBody(4.84143144246472090e+00, -1.16032004402742839e+00, -1.03622044471123109e-01,
			1.66007664274403694e-03, 7.69901118419740425e-03, -6.90460016972063023e-05,
			9.54791938424326609e-04), // Jupiter
		newBody(8.34336671824457987e+00, 4.12479856412430479e+00, -4.03523417114321381e-01,
			-2.76742510726862411e-03, 4.99852801234917238e-03, 2.30417297573763929e-05,
			2.85885980666130812e-04), // Saturn
		newBody(1.28943695621391310e+01, -1.51111514016986312e+01, -2.23307578892655734e-01,
			2.96460137564761618e-03, 2.37847173959480950e-03, -2.96589568540237556e-05,
			4.36624404335156298e-05), // Uranus
		newBody(1.53796971148509165e+01, -2.59193146099879641e+01, 1.79258772950371181e-01,
			2.68067772490389322e-03, 1.62824170038242295e-03, -9.51592254519715870e-05,
			5.15138902046611451e-05), // Neptune
	}

	// The Sun moves so that the system's momentum is zero.
	var px, py, pz float64
	for _, a := range bodies {
		px += float64(a.vx * a.mass)
		py += float64(a.vy * a.mass)
		pz += float64(a.vz * a.mass)
	}
	bodies[0].vx = -px / solarMass
	bodies[0].vy = -py / solarMass
	bodies[0].vz = -pz / solarMass

	fmt.Printf("%.9f\n", energy(bodies))
	for range steps {
		advance(bodies, 0.01)
	}
	fmt.Printf("%.9f\n", energy(bodies))
}
