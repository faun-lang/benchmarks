// CD: aircraft collision detection, 200 frames of N aircraft flying in pairs,
// with a red-black tree for the state, the voxels and the sets seen.
// A Goose translation of Are We Fast Yet's benchmarks/C++/src/cd.h
// (BSD-3-Clause, Purdue University and Apple, from WebKit's JetStream),
// changed to take its number of aircraft as an argument and print the
// collisions it counted. The tree is AWFY's, with its nodes in an array naming
// each other by index, and each frame's motions are kept in one array, where
// a voxel's motions are a run that grows as AWFY's Vector does.
import std;
import os;
import math;

let MIN_X = 0.0;
let MIN_Y = 0.0;
let MAX_X = 1000.0;
let MAX_Y = 1000.0;
let MIN_Z = 0.0;
let MAX_Z = 10.0;
let PROXIMITY_RADIUS = 1.0;
let GOOD_VOXEL_SIZE = PROXIMITY_RADIUS * 2.0;

struct Vector2D { x: f64, y: f64 }

fn plus(a: Vector2D, b: Vector2D) -> Vector2D { Vector2D { x: a.x + b.x, y: a.y + b.y } }
fn minus(a: Vector2D, b: Vector2D) -> Vector2D { Vector2D { x: a.x - b.x, y: a.y - b.y } }

fn compare_numbers(a: f64, b: f64) -> i64 {
    if a == b { return 0; }
    if a < b { return -1; }
    if a > b { return 1; }
    // We say that NaN is smaller than non-NaN.
    if a == a { return 1; }
    return -1;
}

// The order of AWFY's `compareTo`, which the tree's keys need.
fn compare_to(a: Vector2D, b: Vector2D) -> i64 {
    let c = compare_numbers(a.x, b.x);
    if c != 0 { return c; }
    return compare_numbers(a.y, b.y);
}

struct Vector3D { x: f64, y: f64, z: f64 }

fn plus(a: Vector3D, b: Vector3D) -> Vector3D { Vector3D { x: a.x + b.x, y: a.y + b.y, z: a.z + b.z } }
fn minus(a: Vector3D, b: Vector3D) -> Vector3D { Vector3D { x: a.x - b.x, y: a.y - b.y, z: a.z - b.z } }
fn dot(a: Vector3D, b: Vector3D) -> f64 { a.x * b.x + a.y * b.y + a.z * b.z }
fn squared_magnitude(a: Vector3D) -> f64 { a.dot(a) }
fn magnitude(a: Vector3D) -> f64 { sqrt(a.squared_magnitude()) }
fn times(a: Vector3D, amount: f64) -> Vector3D { Vector3D { x: a.x * amount, y: a.y * amount, z: a.z * amount } }

struct CallSign { n: i64 }

fn compare_to(a: CallSign, b: CallSign) -> i64 {
    if a.n < b.n { return -1; }
    if a.n > b.n { return 1; }
    return 0;
}

// --- the red-black tree, as AWFY's ------------------------------------------

let RED = 0;
let BLACK = 1;
// No node, where one is named by index.
let NIL = -1;

struct RedBlackNode<K, V> { key: K, value: V, left: i64, right: i64, parent: i64, color: i64 }

root struct RedBlackTree<K, V> {
    nodes: RedBlackNode<K, V>[>..<] = [],
    // Removed nodes, whose places a put takes first.
    free: i64[>..<] = [],
    root: i64 = NIL,
}

fn color<K, V>(t: RedBlackTree<K, V>&, x: i64) -> i64 {
    return if x == NIL { BLACK } else { t.nodes[x].color };
}

fn tree_minimum<K, V>(t: RedBlackTree<K, V>&, start: i64) -> i64 {
    var x = start;
    while t.nodes[x].left != NIL { x = t.nodes[x].left; }
    return x;
}

fn successor<K, V>(t: RedBlackTree<K, V>&, start: i64) -> i64 {
    var x = start;
    if t.nodes[x].right != NIL { return tree_minimum(t, t.nodes[x].right); }
    var y = t.nodes[x].parent;
    while y != NIL && x == t.nodes[y].right {
        x = y;
        y = t.nodes[y].parent;
    }
    return y;
}

fn find_node<K, V>(t: RedBlackTree<K, V>&, key: K) -> i64 {
    var current = t.root;
    while current != NIL {
        let c = compare_to(key, t.nodes[current].key);
        if c == 0 { return current; }
        current = if c < 0 { t.nodes[current].left } else { t.nodes[current].right };
    }
    return NIL;
}

fn left_rotate<K, V>(t: RedBlackTree<K, V>&, x: i64) {
    let y = t.nodes[x].right;
    // Turn y's left subtree into x's right subtree.
    let y_left = t.nodes[y].left;
    t.nodes[x].right = y_left;
    if y_left != NIL { t.nodes[y_left].parent = x; }
    // Link x's parent to y.
    let x_parent = t.nodes[x].parent;
    t.nodes[y].parent = x_parent;
    if x_parent == NIL { t.root = y; }
    else if x == t.nodes[x_parent].left { t.nodes[x_parent].left = y; }
    else { t.nodes[x_parent].right = y; }
    // Put x on y's left.
    t.nodes[y].left = x;
    t.nodes[x].parent = y;
}

fn right_rotate<K, V>(t: RedBlackTree<K, V>&, y: i64) {
    let x = t.nodes[y].left;
    // Turn x's right subtree into y's left subtree.
    let x_right = t.nodes[x].right;
    t.nodes[y].left = x_right;
    if x_right != NIL { t.nodes[x_right].parent = y; }
    // Link y's parent to x.
    let y_parent = t.nodes[y].parent;
    t.nodes[x].parent = y_parent;
    if y_parent == NIL { t.root = x; }
    else if y == t.nodes[y_parent].left { t.nodes[y_parent].left = x; }
    else { t.nodes[y_parent].right = x; }
    t.nodes[x].right = y;
    t.nodes[y].parent = x;
}

// Puts value at key. If the key was there, its old value goes to `old` and
// the result is true.
fn tree_put<K, V>(t: RedBlackTree<K, V>&, key: K, value: V, old: V&) -> bool {
    var y = NIL;
    var x = t.root;
    while x != NIL {
        y = x;
        let c = compare_to(key, t.nodes[x].key);
        if c == 0 {
            old = t.nodes[x].value;
            t.nodes[x].value = value;
            return true;
        }
        x = if c < 0 { t.nodes[x].left } else { t.nodes[x].right };
    }
    let node = RedBlackNode<K, V> { key: key, value: value, left: NIL, right: NIL, parent: y, color: RED };
    var z = NIL;
    if t.free.len != 0 {
        z = t.free.pop();
        t.nodes[z] = node;
    } else {
        t.nodes.push(node);
        z = t.nodes.len - 1;
    }
    if y == NIL { t.root = z; }
    else if compare_to(key, t.nodes[y].key) < 0 { t.nodes[y].left = z; }
    else { t.nodes[y].right = z; }

    x = z;
    while x != t.root && color(t, t.nodes[x].parent) == RED {
        let parent = t.nodes[x].parent;
        let grandparent = t.nodes[parent].parent;
        if parent == t.nodes[grandparent].left {
            let uncle = t.nodes[grandparent].right;
            if color(t, uncle) == RED {
                // Case 1
                t.nodes[parent].color = BLACK;
                t.nodes[uncle].color = BLACK;
                t.nodes[grandparent].color = RED;
                x = grandparent;
            } else {
                if x == t.nodes[parent].right {
                    // Case 2
                    x = parent;
                    left_rotate(t, x);
                }
                // Case 3
                let p = t.nodes[x].parent;
                let g = t.nodes[p].parent;
                t.nodes[p].color = BLACK;
                t.nodes[g].color = RED;
                right_rotate(t, g);
            }
        } else {
            // Same as "then" clause with "right" and "left" exchanged.
            let uncle = t.nodes[grandparent].left;
            if color(t, uncle) == RED {
                // Case 1
                t.nodes[parent].color = BLACK;
                t.nodes[uncle].color = BLACK;
                t.nodes[grandparent].color = RED;
                x = grandparent;
            } else {
                if x == t.nodes[parent].left {
                    // Case 2
                    x = parent;
                    right_rotate(t, x);
                }
                // Case 3
                let p = t.nodes[x].parent;
                let g = t.nodes[p].parent;
                t.nodes[p].color = BLACK;
                t.nodes[g].color = RED;
                left_rotate(t, g);
            }
        }
    }
    t.nodes[t.root].color = BLACK;
    return false;
}

fn tree_remove<K, V>(t: RedBlackTree<K, V>&, key: K) {
    let z = find_node(t, key);
    if z == NIL { return; }

    // y is the node to be unlinked from the tree.
    let y = if t.nodes[z].left == NIL || t.nodes[z].right == NIL { z } else { successor(t, z) };
    // x is the child of y which might replace y in the tree; it may be NIL.
    let x = if t.nodes[y].left != NIL { t.nodes[y].left } else { t.nodes[y].right };
    let y_parent = t.nodes[y].parent;
    if x != NIL { t.nodes[x].parent = y_parent; }
    let x_parent = y_parent;
    if y_parent == NIL { t.root = x; }
    else if y == t.nodes[y_parent].left { t.nodes[y_parent].left = x; }
    else { t.nodes[y_parent].right = x; }

    if y != z {
        if t.nodes[y].color == BLACK { remove_fixup(t, x, x_parent); }
        let zn = t.nodes[z];
        t.nodes[y].parent = zn.parent;
        t.nodes[y].color = zn.color;
        t.nodes[y].left = zn.left;
        t.nodes[y].right = zn.right;
        if zn.left != NIL { t.nodes[zn.left].parent = y; }
        if zn.right != NIL { t.nodes[zn.right].parent = y; }
        if zn.parent != NIL {
            if t.nodes[zn.parent].left == z { t.nodes[zn.parent].left = y; }
            else { t.nodes[zn.parent].right = y; }
        } else {
            t.root = y;
        }
    } else if t.nodes[y].color == BLACK {
        remove_fixup(t, x, x_parent);
    }
    t.free.push(z);
}

fn remove_fixup<K, V>(t: RedBlackTree<K, V>&, start: i64, start_parent: i64) {
    var x = start;
    var x_parent = start_parent;
    while x != t.root && color(t, x) == BLACK {
        if x == t.nodes[x_parent].left {
            // The text points out that w cannot be NIL. The reason is not
            // obvious from simply looking at the code; it comes about from
            // the properties of the red-black tree.
            var w = t.nodes[x_parent].right;
            if t.nodes[w].color == RED {
                // Case 1
                t.nodes[w].color = BLACK;
                t.nodes[x_parent].color = RED;
                left_rotate(t, x_parent);
                w = t.nodes[x_parent].right;
            }
            if color(t, t.nodes[w].left) == BLACK && color(t, t.nodes[w].right) == BLACK {
                // Case 2
                t.nodes[w].color = RED;
                x = x_parent;
                x_parent = t.nodes[x].parent;
            } else {
                if color(t, t.nodes[w].right) == BLACK {
                    // Case 3
                    t.nodes[t.nodes[w].left].color = BLACK;
                    t.nodes[w].color = RED;
                    right_rotate(t, w);
                    w = t.nodes[x_parent].right;
                }
                // Case 4
                t.nodes[w].color = t.nodes[x_parent].color;
                t.nodes[x_parent].color = BLACK;
                let w_right = t.nodes[w].right;
                if w_right != NIL { t.nodes[w_right].color = BLACK; }
                left_rotate(t, x_parent);
                x = t.root;
                x_parent = t.nodes[x].parent;
            }
        } else {
            // Same as "then" clause with "right" and "left" exchanged.
            var w = t.nodes[x_parent].left;
            if t.nodes[w].color == RED {
                // Case 1
                t.nodes[w].color = BLACK;
                t.nodes[x_parent].color = RED;
                right_rotate(t, x_parent);
                w = t.nodes[x_parent].left;
            }
            if color(t, t.nodes[w].right) == BLACK && color(t, t.nodes[w].left) == BLACK {
                // Case 2
                t.nodes[w].color = RED;
                x = x_parent;
                x_parent = t.nodes[x].parent;
            } else {
                if color(t, t.nodes[w].left) == BLACK {
                    // Case 3
                    t.nodes[t.nodes[w].right].color = BLACK;
                    t.nodes[w].color = RED;
                    left_rotate(t, w);
                    w = t.nodes[x_parent].left;
                }
                // Case 4
                t.nodes[w].color = t.nodes[x_parent].color;
                t.nodes[x_parent].color = BLACK;
                let w_left = t.nodes[w].left;
                if w_left != NIL { t.nodes[w_left].color = BLACK; }
                right_rotate(t, x_parent);
                x = t.root;
                x_parent = t.nodes[x].parent;
            }
        }
    }
    if x != NIL { t.nodes[x].color = BLACK; }
}

// The nodes in key order, first to last, each named by index.
fn first<K, V>(t: RedBlackTree<K, V>&) -> i64 {
    return if t.root == NIL { NIL } else { tree_minimum(t, t.root) };
}

// --- the detector -------------------------------------------------------------

struct Motion { callsign: CallSign, pos_one: Vector3D, pos_two: Vector3D }

struct Collision { aircraft_a: CallSign, aircraft_b: CallSign, position: Vector3D }

struct Aircraft { callsign: CallSign, position: Vector3D }

fn delta(m: Motion) -> Vector3D { m.pos_two.minus(m.pos_one) }

fn in_bounds(p: Vector3D) -> bool {
    return p.x >= MIN_X && p.x <= MAX_X && p.y >= MIN_Y && p.y <= MAX_Y && p.z >= MIN_Z && p.z <= MAX_Z;
}

// Where the two aircraft come within the proximity radius of each other
// during the frame, if they do: that goes to `result`, and the answer is true.
fn find_intersection(one: Motion, other: Motion, result: Vector3D&) -> bool {
    let init1 = one.pos_one;
    let init2 = other.pos_one;
    let vec1 = one.delta();
    let vec2 = other.delta();
    let radius = PROXIMITY_RADIUS;

    // The two points move along their segments at constant speed; look for
    // the times v at which their distance is the radius, solving
    // 0 = c + bv + av^2.
    let a = vec2.minus(vec1).squared_magnitude();
    if a != 0.0 {
        let b = 2.0 * init1.minus(init2).dot(vec1.minus(vec2));
        let c = -radius * radius + init2.minus(init1).squared_magnitude();
        let discr = b * b - 4.0 * a * c;
        if discr < 0.0 { return false; }

        let v1 = (-b - sqrt(discr)) / (2.0 * a);
        let v2 = (-b + sqrt(discr)) / (2.0 * a);

        if v1 <= v2 && ((v1 <= 1.0 && 1.0 <= v2) || (v1 <= 0.0 && 0.0 <= v2) || (0.0 <= v1 && v2 <= 1.0)) {
            // A collision that started before this frame is reported at its
            // start, and one that started during it at that moment.
            let v = if v1 <= 0.0 { 0.0 } else { v1 };
            let result1 = init1.plus(vec1.times(v));
            let result2 = init2.plus(vec2.times(v));
            let at = result1.plus(result2).times(0.5);
            if in_bounds(at) {
                result = at;
                return true;
            }
        }
        return false;
    }

    // The planes keep the same distance all the time: take it at the start.
    let dist = init2.minus(init1).magnitude();
    if dist <= radius {
        result = init1.plus(init2).times(0.5);
        return true;
    }
    return false;
}

let HORIZONTAL = Vector2D { x: GOOD_VOXEL_SIZE, y: 0.0 };
let VERTICAL = Vector2D { x: 0.0, y: GOOD_VOXEL_SIZE };

// A voxel's motions: the first `count` of `capacity` motions of the frame's
// array from `start` on. A full run moves to the array's end with twice the
// room, as AWFY's Vector grows, unless it is already there.
struct Run { start: i64, count: i64, capacity: i64 }

fn run_push(pool: Motion[>..]&, r: Run&, m: Motion) {
    if r.count == r.capacity {
        if r.start + r.capacity != pool.len {
            let start = pool.len;
            for i in r.count { pool.push(pool[r.start + i]); }
            r.start = start;
        }
        for i in r.capacity { pool.push(m); }
        r.capacity *= 2;
    }
    pool[r.start + r.count] = m;
    r.count += 1;
}

fn is_in_voxel(voxel: Vector2D, motion: Motion) -> bool {
    if voxel.x > MAX_X || voxel.x < MIN_X || voxel.y > MAX_Y || voxel.y < MIN_Y { return false; }

    let init = motion.pos_one;
    let fin = motion.pos_two;

    let v_s = GOOD_VOXEL_SIZE;
    let r = PROXIMITY_RADIUS / 2.0;

    let v_x = voxel.x;
    let x0 = init.x;
    let xv = fin.x - init.x;

    let v_y = voxel.y;
    let y0 = init.y;
    let yv = fin.y - init.y;

    var low_x = (v_x - r - x0) / xv;
    var high_x = (v_x + v_s + r - x0) / xv;
    if xv < 0.0 { swap(low_x, high_x); }

    var low_y = (v_y - r - y0) / yv;
    var high_y = (v_y + v_s + r - y0) / yv;
    if yv < 0.0 { swap(low_y, high_y); }

    return ((xv == 0.0 && v_x <= x0 + r && x0 - r <= v_x + v_s) // no motion in x
            || (low_x <= 1.0 && 1.0 <= high_x)
            || (low_x <= 0.0 && 0.0 <= high_x)
            || (0.0 <= low_x && high_x <= 1.0))
        && ((yv == 0.0 && v_y <= y0 + r && y0 - r <= v_y + v_s) // no motion in y
            || ((low_y <= 1.0 && 1.0 <= high_y)
                || (low_y <= 0.0 && 0.0 <= high_y)
                || (0.0 <= low_y && high_y <= 1.0)))
        && (xv == 0.0 || yv == 0.0 // no motion in x or y or both
            || (low_y <= high_x && high_x <= high_y)
            || (low_y <= low_x && low_x <= high_y)
            || (low_x <= low_y && high_y <= high_x));
}

fn put_into_map(voxel_map: RedBlackTree<Vector2D, Run>&, motions: Motion[>..]&, voxel: Vector2D, motion: Motion) {
    let node = find_node(voxel_map, voxel);
    if node != NIL {
        run_push(motions, voxel_map.nodes[node].value, motion);
    } else {
        motions.push(motion);
        let run = Run { start: motions.len - 1, count: 1, capacity: 1 };
        var old = run;
        tree_put(voxel_map, voxel, run, old);
    }
}

recursive fn recurse(voxel_map: RedBlackTree<Vector2D, Run>&, motions: Motion[>..]&,
                     seen: RedBlackTree<Vector2D, bool>&, next_voxel: Vector2D, motion: Motion) {
    if !is_in_voxel(next_voxel, motion) { return; }
    var was = false;
    if tree_put(seen, next_voxel, true, was) && was { return; }
    put_into_map(voxel_map, motions, next_voxel, motion);

    recurse(voxel_map, motions, seen, next_voxel.minus(HORIZONTAL), motion);
    recurse(voxel_map, motions, seen, next_voxel.plus(HORIZONTAL), motion);
    recurse(voxel_map, motions, seen, next_voxel.minus(VERTICAL), motion);
    recurse(voxel_map, motions, seen, next_voxel.plus(VERTICAL), motion);
    recurse(voxel_map, motions, seen, next_voxel.minus(HORIZONTAL).minus(VERTICAL), motion);
    recurse(voxel_map, motions, seen, next_voxel.minus(HORIZONTAL).plus(VERTICAL), motion);
    recurse(voxel_map, motions, seen, next_voxel.plus(HORIZONTAL).minus(VERTICAL), motion);
    recurse(voxel_map, motions, seen, next_voxel.plus(HORIZONTAL).plus(VERTICAL), motion);
}

fn voxel_hash(position: Vector3D) -> Vector2D {
    let x_div = (position.x / GOOD_VOXEL_SIZE) as i32;
    let y_div = (position.y / GOOD_VOXEL_SIZE) as i32;
    var x = GOOD_VOXEL_SIZE * (x_div as f64);
    var y = GOOD_VOXEL_SIZE * (y_div as f64);
    if position.x < 0.0 { x -= GOOD_VOXEL_SIZE; }
    if position.y < 0.0 { y -= GOOD_VOXEL_SIZE; }
    return Vector2D { x: x, y: y };
}

fn draw_motion_on_voxel_map(voxel_map: RedBlackTree<Vector2D, Run>&, motions: Motion[>..]&, motion: Motion) {
    var seen = RedBlackTree<Vector2D, bool> {};
    recurse(voxel_map, motions, seen, voxel_hash(motion.pos_one), motion);
}

// The collisions in a frame, as AWFY's CollisionDetector finds them, with the
// state its aircraft were in at the last frame.
fn handle_new_frame(state: RedBlackTree<CallSign, Vector3D>&, frame: Aircraft[:]) -> Collision[>..] {
    var motions: Motion[>..] = [];
    var seen = RedBlackTree<CallSign, bool> {};

    for aircraft in frame {
        // Treat newly introduced aircraft as if they were stationary.
        var old_position = aircraft.position;
        tree_put(state, aircraft.callsign, aircraft.position, old_position);
        var was = false;
        tree_put(seen, aircraft.callsign, true, was);
        motions.push(Motion { callsign: aircraft.callsign, pos_one: old_position, pos_two: aircraft.position });
    }

    var to_remove: CallSign[>..] = [];
    var node = first(state);
    while node != NIL {
        let callsign = state.nodes[node].key;
        let s = find_node(seen, callsign);
        if s == NIL || !seen.nodes[s].value { to_remove.push(callsign); }
        node = successor(state, node);
    }
    for callsign in to_remove { tree_remove(state, callsign); }

    // The voxels that more than one aircraft passes through, each with the
    // motions that do: AWFY's reduceCollisionSet.
    var voxel_map = RedBlackTree<Vector2D, Run> {};
    var voxel_motions: Motion[>..] = [];
    for motion in motions { draw_motion_on_voxel_map(voxel_map, voxel_motions, motion); }
    var all_reduced: Run[>..] = [];
    var voxel = first(voxel_map);
    while voxel != NIL {
        let run = voxel_map.nodes[voxel].value;
        if run.count > 1 { all_reduced.push(run); }
        voxel = successor(voxel_map, voxel);
    }

    var collisions: Collision[>..] = [];
    for reduced in all_reduced {
        let these = voxel_motions[reduced.start..reduced.start + reduced.count];
        for i in these.len {
            let motion1 = these[i];
            for motion2 in these[i + 1..] {
                var position = Vector3D { x: 0.0, y: 0.0, z: 0.0 };
                if find_intersection(motion1, motion2, position) {
                    collisions.push(Collision { aircraft_a: motion1.callsign, aircraft_b: motion2.callsign, position: position });
                }
            }
        }
    }
    return collisions;
}

// --- the simulator ------------------------------------------------------------

fn simulate(aircraft: CallSign[:], time: f64) -> Aircraft[>..] {
    var frame: Aircraft[>..] = [];
    var i = 0;
    while i < aircraft.len {
        frame.push(Aircraft {
            callsign: aircraft[i],
            position: Vector3D { x: time, y: cos(time) * 2.0 + i * 3.0, z: 10.0 },
        });
        frame.push(Aircraft {
            callsign: aircraft[i + 1],
            position: Vector3D { x: time, y: sin(time) * 2.0 + i * 3.0, z: 10.0 },
        });
        i += 2;
    }
    return frame;
}

fn benchmark(num_aircrafts: i64) -> i64 {
    let num_frames = 200;
    var aircraft: CallSign[>..] = [];
    for i in num_aircrafts { aircraft.push(CallSign { n: i }); }
    var state = RedBlackTree<CallSign, Vector3D> {};
    var actual_collisions = 0;
    for i in num_frames {
        let time = i / 10.0;
        let frame = simulate(aircraft, time);
        let collisions = handle_new_frame(state, frame);
        actual_collisions += collisions.len;
    }
    return actual_collisions;
}

// AWFY's expected count for its sizes, where it has one, else -1.
fn expected_collisions(num_aircrafts: i64) -> i64 {
    return match num_aircrafts {
        1000 => 14484,
        500 => 14484,
        250 => 10830,
        200 => 8655,
        100 => 4305,
        10 => 390,
        2 => 42,
        _ => -1,
    };
}

fn main() {
    let num_aircrafts, ok = parse_int(args()[1]);
    guard ok else { abort("usage: cd N"); }
    let collisions = benchmark(num_aircrafts);
    print(collisions, " collisions");
    let expected = expected_collisions(num_aircrafts);
    if expected == -1 { print("no count to check against"); }
    else if expected == collisions { print("as expected"); }
    else {
        print("expected ", expected);
        exit(1);
    }
}
