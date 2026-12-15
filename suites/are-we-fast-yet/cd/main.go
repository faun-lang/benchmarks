// CD: aircraft collision detection, 200 frames of N aircraft flying in pairs,
// with a red-black tree for the state, the voxels and the sets seen.
// A Go translation of Are We Fast Yet's benchmarks/C++/src/cd.h (BSD-3-Clause,
// Purdue University and Apple, from WebKit's JetStream), changed to take its
// number of aircraft as an argument and print the collisions it counted.
// AWFY's Vector is a slice.
// A product added to another value is rounded with float64(…), which keeps
// Go from fusing the two into one instruction, as no other language does.
package main

import (
	"fmt"
	"math"
	"os"
	"strconv"
)

const (
	minX            = 0.0
	minY            = 0.0
	maxX            = 1000.0
	maxY            = 1000.0
	minZ            = 0.0
	maxZ            = 10.0
	proximityRadius = 1.0
	goodVoxelSize   = proximityRadius * 2.0
)

type Vector2D struct{ x, y float64 }

func compareNumbers(a, b float64) int {
	if a == b {
		return 0
	}
	if a < b {
		return -1
	}
	if a > b {
		return 1
	}
	// We say that NaN is smaller than non-NaN.
	if a == a {
		return 1
	}
	return -1
}

func (v Vector2D) plus(o Vector2D) Vector2D  { return Vector2D{v.x + o.x, v.y + o.y} }
func (v Vector2D) minus(o Vector2D) Vector2D { return Vector2D{v.x - o.x, v.y - o.y} }

func (v Vector2D) CompareTo(o Vector2D) int {
	result := compareNumbers(v.x, o.x)
	if result != 0 {
		return result
	}
	return compareNumbers(v.y, o.y)
}

type Vector3D struct{ x, y, z float64 }

func (v Vector3D) plus(o Vector3D) Vector3D  { return Vector3D{v.x + o.x, v.y + o.y, v.z + o.z} }
func (v Vector3D) minus(o Vector3D) Vector3D { return Vector3D{v.x - o.x, v.y - o.y, v.z - o.z} }
func (v Vector3D) dot(o Vector3D) float64 {
	return float64(v.x*o.x) + float64(v.y*o.y) + float64(v.z*o.z)
}
func (v Vector3D) squaredMagnitude() float64 { return v.dot(v) }
func (v Vector3D) magnitude() float64        { return math.Sqrt(v.squaredMagnitude()) }
func (v Vector3D) times(k float64) Vector3D {
	return Vector3D{float64(v.x * k), float64(v.y * k), float64(v.z * k)}
}

// --- the red-black tree, as AWFY's --------------------------------------------

// Comparable is a key of a RedBlackTree.
type Comparable[K any] interface {
	CompareTo(K) int
}

type color bool

const (
	red   color = false
	black color = true
)

type node[K Comparable[K], V any] struct {
	key                 K
	value               V
	left, right, parent *node[K, V]
	color               color
}

func treeMinimum[K Comparable[K], V any](x *node[K, V]) *node[K, V] {
	for x.left != nil {
		x = x.left
	}
	return x
}

func (x *node[K, V]) successor() *node[K, V] {
	if x.right != nil {
		return treeMinimum(x.right)
	}
	y := x.parent
	for y != nil && x == y.right {
		x = y
		y = y.parent
	}
	return y
}

func isBlack[K Comparable[K], V any](n *node[K, V]) bool { return n == nil || n.color == black }

// RedBlackTree maps keys to values in order.
type RedBlackTree[K Comparable[K], V any] struct {
	root *node[K, V]
}

func (t *RedBlackTree[K, V]) leftRotate(x *node[K, V]) {
	y := x.right
	// Turn y's left subtree into x's right subtree.
	x.right = y.left
	if y.left != nil {
		y.left.parent = x
	}
	// Link x's parent to y.
	y.parent = x.parent
	if x.parent == nil {
		t.root = y
	} else if x == x.parent.left {
		x.parent.left = y
	} else {
		x.parent.right = y
	}
	// Put x on y's left.
	y.left = x
	x.parent = y
}

func (t *RedBlackTree[K, V]) rightRotate(y *node[K, V]) {
	x := y.left
	// Turn x's right subtree into y's left subtree.
	y.left = x.right
	if x.right != nil {
		x.right.parent = y
	}
	// Link y's parent to x.
	x.parent = y.parent
	if y.parent == nil {
		t.root = x
	} else if y == y.parent.left {
		y.parent.left = x
	} else {
		y.parent.right = x
	}
	x.right = y
	y.parent = x
}

// Put sets key to value, and returns the old value and whether there was one.
func (t *RedBlackTree[K, V]) Put(key K, value V) (V, bool) {
	var y *node[K, V]
	x := t.root
	for x != nil {
		y = x
		comparison := key.CompareTo(x.key)
		if comparison < 0 {
			x = x.left
		} else if comparison > 0 {
			x = x.right
		} else {
			old := x.value
			x.value = value
			return old, true
		}
	}
	z := &node[K, V]{key: key, value: value, parent: y, color: red}
	if y == nil {
		t.root = z
	} else if key.CompareTo(y.key) < 0 {
		y.left = z
	} else {
		y.right = z
	}

	x = z
	for x != t.root && x.parent.color == red {
		if x.parent == x.parent.parent.left {
			u := x.parent.parent.right
			if u != nil && u.color == red {
				// Case 1
				x.parent.color = black
				u.color = black
				x.parent.parent.color = red
				x = x.parent.parent
			} else {
				if x == x.parent.right {
					// Case 2
					x = x.parent
					t.leftRotate(x)
				}
				// Case 3
				x.parent.color = black
				x.parent.parent.color = red
				t.rightRotate(x.parent.parent)
			}
		} else {
			// Same as "then" clause with "right" and "left" exchanged.
			u := x.parent.parent.left
			if u != nil && u.color == red {
				// Case 1
				x.parent.color = black
				u.color = black
				x.parent.parent.color = red
				x = x.parent.parent
			} else {
				if x == x.parent.left {
					// Case 2
					x = x.parent
					t.rightRotate(x)
				}
				// Case 3
				x.parent.color = black
				x.parent.parent.color = red
				t.leftRotate(x.parent.parent)
			}
		}
	}
	t.root.color = black
	var zero V
	return zero, false
}

func (t *RedBlackTree[K, V]) findNode(key K) *node[K, V] {
	current := t.root
	for current != nil {
		comparison := key.CompareTo(current.key)
		if comparison == 0 {
			return current
		}
		if comparison < 0 {
			current = current.left
		} else {
			current = current.right
		}
	}
	return nil
}

// Get returns key's value, and whether there is one.
func (t *RedBlackTree[K, V]) Get(key K) (V, bool) {
	n := t.findNode(key)
	if n == nil {
		var zero V
		return zero, false
	}
	return n.value, true
}

// ForEach calls fn with each key and value in order.
func (t *RedBlackTree[K, V]) ForEach(fn func(K, V)) {
	if t.root == nil {
		return
	}
	for current := treeMinimum(t.root); current != nil; current = current.successor() {
		fn(current.key, current.value)
	}
}

// Remove takes key and its value out of the tree.
func (t *RedBlackTree[K, V]) Remove(key K) {
	z := t.findNode(key)
	if z == nil {
		return
	}

	// y is the node to be unlinked from the tree.
	y := z
	if z.left != nil && z.right != nil {
		y = z.successor()
	}
	// x is the child of y which might replace y in the tree; it may be nil.
	x := y.right
	if y.left != nil {
		x = y.left
	}
	xParent := y.parent
	if x != nil {
		x.parent = y.parent
	}
	if y.parent == nil {
		t.root = x
	} else if y == y.parent.left {
		y.parent.left = x
	} else {
		y.parent.right = x
	}

	if y != z {
		if y.color == black {
			t.removeFixup(x, xParent)
		}
		y.parent = z.parent
		y.color = z.color
		y.left = z.left
		y.right = z.right
		if z.left != nil {
			z.left.parent = y
		}
		if z.right != nil {
			z.right.parent = y
		}
		if z.parent != nil {
			if z.parent.left == z {
				z.parent.left = y
			} else {
				z.parent.right = y
			}
		} else {
			t.root = y
		}
	} else if y.color == black {
		t.removeFixup(x, xParent)
	}
}

func (t *RedBlackTree[K, V]) removeFixup(x, xParent *node[K, V]) {
	for x != t.root && isBlack(x) {
		if x == xParent.left {
			// The text points out that w cannot be nil. The reason is not
			// obvious from simply looking at the code; it comes about from
			// the properties of the red-black tree.
			w := xParent.right
			if w.color == red {
				// Case 1
				w.color = black
				xParent.color = red
				t.leftRotate(xParent)
				w = xParent.right
			}
			if isBlack(w.left) && isBlack(w.right) {
				// Case 2
				w.color = red
				x = xParent
				xParent = x.parent
			} else {
				if isBlack(w.right) {
					// Case 3
					w.left.color = black
					w.color = red
					t.rightRotate(w)
					w = xParent.right
				}
				// Case 4
				w.color = xParent.color
				xParent.color = black
				if w.right != nil {
					w.right.color = black
				}
				t.leftRotate(xParent)
				x = t.root
				xParent = x.parent
			}
		} else {
			// Same as "then" clause with "right" and "left" exchanged.
			w := xParent.left
			if w.color == red {
				// Case 1
				w.color = black
				xParent.color = red
				t.rightRotate(xParent)
				w = xParent.left
			}
			if isBlack(w.right) && isBlack(w.left) {
				// Case 2
				w.color = red
				x = xParent
				xParent = x.parent
			} else {
				if isBlack(w.left) {
					// Case 3
					w.right.color = black
					w.color = red
					t.leftRotate(w)
					w = xParent.left
				}
				// Case 4
				w.color = xParent.color
				xParent.color = black
				if w.left != nil {
					w.left.color = black
				}
				t.rightRotate(xParent)
				x = t.root
				xParent = x.parent
			}
		}
	}
	if x != nil {
		x.color = black
	}
}

// --- the detector ---------------------------------------------------------------

type CallSign int32

func (c CallSign) CompareTo(o CallSign) int {
	if c == o {
		return 0
	}
	if c < o {
		return -1
	}
	return 1
}

type Motion struct {
	callsign       CallSign
	posOne, posTwo Vector3D
}

type Aircraft struct {
	callsign CallSign
	position Vector3D
}

type Collision struct {
	aircraftA, aircraftB CallSign
	position             Vector3D
}

func (m *Motion) delta() Vector3D { return m.posTwo.minus(m.posOne) }

// findIntersection is where the two aircraft come within the proximity
// radius of each other during the frame, if they do.
func (m *Motion) findIntersection(other *Motion) (Vector3D, bool) {
	init1 := m.posOne
	init2 := other.posOne
	vec1 := m.delta()
	vec2 := other.delta()
	radius := proximityRadius

	// The two points move along their segments at constant speed; look for
	// the times v at which their distance is the radius, solving
	// 0 = c + bv + av^2.
	a := vec2.minus(vec1).squaredMagnitude()
	if a != 0.0 {
		b := 2.0 * init1.minus(init2).dot(vec1.minus(vec2))
		c := -float64(radius*radius) + init2.minus(init1).squaredMagnitude()
		discr := float64(b*b) - float64(4.0*a*c)
		if discr < 0.0 {
			return Vector3D{}, false
		}

		v1 := (-b - math.Sqrt(discr)) / (2.0 * a)
		v2 := (-b + math.Sqrt(discr)) / (2.0 * a)

		if v1 <= v2 && ((v1 <= 1.0 && 1.0 <= v2) || (v1 <= 0.0 && 0.0 <= v2) ||
			(0.0 <= v1 && v2 <= 1.0)) {
			// A collision that started before this frame is reported at its
			// start, and one that started during it at that moment.
			v := v1
			if v1 <= 0.0 {
				v = 0.0
			}
			result1 := init1.plus(vec1.times(v))
			result2 := init2.plus(vec2.times(v))
			result := result1.plus(result2).times(0.5)
			if result.x >= minX && result.x <= maxX && result.y >= minY &&
				result.y <= maxY && result.z >= minZ && result.z <= maxZ {
				return result, true
			}
		}
		return Vector3D{}, false
	}

	// The planes keep the same distance all the time: take it at the start.
	dist := init2.minus(init1).magnitude()
	if dist <= radius {
		return init1.plus(init2).times(0.5), true
	}
	return Vector3D{}, false
}

var (
	horizontal = Vector2D{goodVoxelSize, 0.0}
	vertical   = Vector2D{0.0, goodVoxelSize}
)

type voxelMap = RedBlackTree[Vector2D, *[]Motion]

func isInVoxel(voxel Vector2D, motion *Motion) bool {
	if voxel.x > maxX || voxel.x < minX || voxel.y > maxY || voxel.y < minY {
		return false
	}

	init := motion.posOne
	fin := motion.posTwo

	vS := goodVoxelSize
	r := proximityRadius / 2.0

	vX := voxel.x
	x0 := init.x
	xv := fin.x - init.x

	vY := voxel.y
	y0 := init.y
	yv := fin.y - init.y

	lowX := (vX - r - x0) / xv
	highX := (vX + vS + r - x0) / xv
	if xv < 0.0 {
		lowX, highX = highX, lowX
	}

	lowY := (vY - r - y0) / yv
	highY := (vY + vS + r - y0) / yv
	if yv < 0.0 {
		lowY, highY = highY, lowY
	}

	return ((xv == 0.0 && vX <= x0+r && x0-r <= vX+vS) /* no motion in x */ ||
		(lowX <= 1.0 && 1.0 <= highX) || (lowX <= 0.0 && 0.0 <= highX) ||
		(0.0 <= lowX && highX <= 1.0)) &&
		((yv == 0.0 && vY <= y0+r && y0-r <= vY+vS) /* no motion in y */ ||
			((lowY <= 1.0 && 1.0 <= highY) || (lowY <= 0.0 && 0.0 <= highY) ||
				(0.0 <= lowY && highY <= 1.0))) &&
		(xv == 0.0 || yv == 0.0 || /* no motion in x or y or both */
			(lowY <= highX && highX <= highY) ||
			(lowY <= lowX && lowX <= highY) ||
			(lowX <= lowY && highY <= highX))
}

func putIntoMap(voxels *voxelMap, voxel Vector2D, motion *Motion) {
	array, ok := voxels.Get(voxel)
	if !ok {
		voxels.Put(voxel, &[]Motion{*motion})
	} else {
		*array = append(*array, *motion)
	}
}

func recurse(voxels *voxelMap, seen *RedBlackTree[Vector2D, bool], nextVoxel Vector2D, motion *Motion) {
	if !isInVoxel(nextVoxel, motion) {
		return
	}
	if old, _ := seen.Put(nextVoxel, true); old {
		return
	}
	putIntoMap(voxels, nextVoxel, motion)

	recurse(voxels, seen, nextVoxel.minus(horizontal), motion)
	recurse(voxels, seen, nextVoxel.plus(horizontal), motion)
	recurse(voxels, seen, nextVoxel.minus(vertical), motion)
	recurse(voxels, seen, nextVoxel.plus(vertical), motion)
	recurse(voxels, seen, nextVoxel.minus(horizontal).minus(vertical), motion)
	recurse(voxels, seen, nextVoxel.minus(horizontal).plus(vertical), motion)
	recurse(voxels, seen, nextVoxel.plus(horizontal).minus(vertical), motion)
	recurse(voxels, seen, nextVoxel.plus(horizontal).plus(vertical), motion)
}

func voxelHash(position Vector3D) Vector2D {
	xDiv := int32(position.x / goodVoxelSize)
	yDiv := int32(position.y / goodVoxelSize)
	x := goodVoxelSize * float64(xDiv)
	y := goodVoxelSize * float64(yDiv)
	if position.x < 0 {
		x -= goodVoxelSize
	}
	if position.y < 0 {
		y -= goodVoxelSize
	}
	return Vector2D{x, y}
}

func drawMotionOnVoxelMap(voxels *voxelMap, motion *Motion) {
	seen := &RedBlackTree[Vector2D, bool]{}
	recurse(voxels, seen, voxelHash(motion.posOne), motion)
}

// reduceCollisionSet is the voxels that more than one aircraft passes
// through, each with the motions that do.
func reduceCollisionSet(motions []Motion) [][]Motion {
	voxels := &voxelMap{}
	for i := range motions {
		drawMotionOnVoxelMap(voxels, &motions[i])
	}
	var result [][]Motion
	voxels.ForEach(func(_ Vector2D, motions *[]Motion) {
		if len(*motions) > 1 {
			result = append(result, *motions)
		}
	})
	return result
}

type CollisionDetector struct {
	state RedBlackTree[CallSign, Vector3D]
}

func (d *CollisionDetector) handleNewFrame(frame []Aircraft) []Collision {
	var motions []Motion
	seen := &RedBlackTree[CallSign, bool]{}

	for _, aircraft := range frame {
		oldPosition, had := d.state.Put(aircraft.callsign, aircraft.position)
		newPosition := aircraft.position
		seen.Put(aircraft.callsign, true)
		if !had {
			// Treat newly introduced aircraft as if they were stationary.
			oldPosition = newPosition
		}
		motions = append(motions, Motion{aircraft.callsign, oldPosition, newPosition})
	}

	var toRemove []CallSign
	d.state.ForEach(func(callsign CallSign, _ Vector3D) {
		if wasSeen, _ := seen.Get(callsign); !wasSeen {
			toRemove = append(toRemove, callsign)
		}
	})
	for _, callsign := range toRemove {
		d.state.Remove(callsign)
	}

	allReduced := reduceCollisionSet(motions)
	var collisions []Collision
	for _, reduced := range allReduced {
		for i := range reduced {
			motion1 := &reduced[i]
			for j := i + 1; j < len(reduced); j++ {
				motion2 := &reduced[j]
				if collision, ok := motion1.findIntersection(motion2); ok {
					collisions = append(collisions, Collision{motion1.callsign, motion2.callsign, collision})
				}
			}
		}
	}
	return collisions
}

// --- the simulator --------------------------------------------------------------

type Simulator struct {
	aircraft []CallSign
}

func newSimulator(numAircraft int) *Simulator {
	s := &Simulator{}
	for i := range numAircraft {
		s.aircraft = append(s.aircraft, CallSign(i))
	}
	return s
}

func (s *Simulator) simulate(time float64) []Aircraft {
	var frame []Aircraft
	for i := 0; i < len(s.aircraft); i += 2 {
		frame = append(frame, Aircraft{s.aircraft[i],
			Vector3D{time, float64(math.Cos(time)*2) + float64(float64(i)*3), 10}})
		frame = append(frame, Aircraft{s.aircraft[i+1],
			Vector3D{time, float64(math.Sin(time)*2) + float64(float64(i)*3), 10}})
	}
	return frame
}

func benchmark(numAircrafts int) int {
	numFrames := 200
	simulator := newSimulator(numAircrafts)
	detector := &CollisionDetector{}
	actualCollisions := 0
	for i := range numFrames {
		time := float64(i) / 10.0
		collisions := detector.handleNewFrame(simulator.simulate(time))
		actualCollisions += len(collisions)
	}
	return actualCollisions
}

// expectedCollisions is AWFY's expected count for its sizes, where it has one.
func expectedCollisions(numAircrafts int) (int, bool) {
	switch numAircrafts {
	case 1000:
		return 14484, true
	case 500:
		return 14484, true
	case 250:
		return 10830, true
	case 200:
		return 8655, true
	case 100:
		return 4305, true
	case 10:
		return 390, true
	case 2:
		return 42, true
	}
	return 0, false
}

func main() {
	numAircrafts, _ := strconv.Atoi(os.Args[1])
	collisions := benchmark(numAircrafts)
	fmt.Printf("%d collisions\n", collisions)
	expected, ok := expectedCollisions(numAircrafts)
	switch {
	case !ok:
		fmt.Println("no count to check against")
	case expected == collisions:
		fmt.Println("as expected")
	default:
		fmt.Printf("expected %d\n", expected)
		os.Exit(1)
	}
}
