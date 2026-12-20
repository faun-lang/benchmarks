// CD: detect aircraft that come within a mile of each other, testing only those that share a voxel.
import std;
import math;
import os;
import dictionary;

let FRAMES = 100;
let WIDTH = 1000.0;
let HEIGHT = 10.0;

struct Vector { x: f64, y: f64, z: f64 }

fn dot(a: Vector, b: Vector) -> f64 { a.x * b.x + a.y * b.y + a.z * b.z }

struct Aircraft { position: Vector, velocity: Vector }
struct Motion { from: Vector, to: Vector }
struct Voxel { x: i64, y: i64 }

fn hash(v: Voxel) -> u64 { hash_combine(hash(v.x), hash(v.y)) }

// A motion in a voxel's list, and the entry before it in that list.
struct Entry { motion: i64, previous: i64 }

// The times from 0 to 1 at which a point moving from `from` by `by` is within
// half a mile of the voxel that starts at `low`, as the first and last.
fn between(low: f64, from: f64, by: f64) -> f64, f64 {
    let lo = low - 0.5;
    let hi = low + 2.5;
    if by == 0.0 {
        if lo <= from && from <= hi { return 0.0, 1.0; }
        return 1.0, 0.0;
    }
    let a = (lo - from) / by;
    let b = (hi - from) / by;
    return min(a, b), max(a, b);
}

// Whether the motion passes within half a mile of the voxel, seen from above.
fn touches(m: Motion, v: Voxel) -> bool {
    let first_x, last_x = between((2 * v.x) as f64, m.from.x, m.to.x - m.from.x);
    let first_y, last_y = between((2 * v.y) as f64, m.from.y, m.to.y - m.from.y);
    return max(max(first_x, first_y), 0.0) <= min(min(last_x, last_y), 1.0);
}

// Whether the two aircraft come within a mile of each other during their motions.
fn collides(m: Motion, o: Motion) -> bool {
    let p = o.from - m.from;
    let w = (o.to - o.from) - (m.to - m.from);
    let a = w.dot(w);
    let b = 2.0 * p.dot(w);
    let c = p.dot(p) - 1.0;
    if a == 0.0 { return c <= 0.0; }
    let discriminant = b * b - 4.0 * a * c;
    if discriminant < 0.0 { return false; }
    let root = sqrt(discriminant);
    return (-b - root) / (2.0 * a) <= 1.0 && (-b + root) / (2.0 * a) >= 0.0;
}

var state: u64 = 42;

// SplitMix64.
fn next() -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

fn uniform() -> f64 { (next() >> 11) as f64 / 9007199254740992.0 }

// Move along one axis, bouncing off the walls at 0 and `limit`.
fn fly(position: f64&, velocity: f64&, limit: f64) {
    position += velocity;
    if position < 0.0 {
        position = -position;
        velocity = -velocity;
    } else if position > limit {
        position = limit - (position - limit);
        velocity = -velocity;
    }
}

fn voxel_of(position: f64) -> i64 { floor(position / 2.0) as i64 }

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: cd AIRCRAFT"); }
    let depth = n as f64 / 50.0;
    var aircraft: Aircraft[>..] = [];
    for i in n {
        let position = Vector { uniform() * WIDTH, uniform() * depth, uniform() * HEIGHT };
        let velocity = Vector { uniform() * 2.0 - 1.0, uniform() * 2.0 - 1.0, uniform() * 0.2 - 0.1 };
        aircraft.push(Aircraft { position, velocity });
    }

    var entries = 0;
    var pairs = 0;
    var collisions = 0;
    var motions: Motion[>..] = [];
    for frame in FRAMES {
        motions.clear();
        for &a in aircraft {
            let from = a.position;
            fly(a.position.x, a.velocity.x, WIDTH);
            fly(a.position.y, a.velocity.y, depth);
            fly(a.position.z, a.velocity.z, HEIGHT);
            motions.push(Motion { from, a.position });
        }

        // Each voxel's number, and the last entry of its list.
        var voxels = dictionary<Voxel, i64> {};
        var lasts: i64[>..] = [];
        var lists: Entry[>..] = [];
        for m, i in motions {
            for x in voxel_of(min(m.from.x, m.to.x) - 0.5)..voxel_of(max(m.from.x, m.to.x) + 0.5) + 1 {
                for y in voxel_of(min(m.from.y, m.to.y) - 0.5)..voxel_of(max(m.from.y, m.to.y) + 0.5) + 1 {
                    let v = Voxel { x, y };
                    if !m.touches(v) { continue; }
                    let number: i64 = voxels.get_or_insert(v, lasts.len);
                    if number == lasts.len { lasts.push(-1); }
                    lists.push(Entry { i, lasts[number] });
                    lasts[number] = lists.len - 1;
                }
            }
        }

        for last in lasts {
            var entry = last;
            while entry >= 0 {
                entries++;
                var other = lists[entry].previous;
                while other >= 0 {
                    pairs++;
                    if motions[lists[entry].motion].collides(motions[lists[other].motion]) { collisions++; }
                    other = lists[other].previous;
                }
                entry = lists[entry].previous;
            }
        }
    }
    print(entries, " ", pairs, " ", collisions);
}
