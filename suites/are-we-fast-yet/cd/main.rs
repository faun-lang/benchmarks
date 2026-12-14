// CD: aircraft collision detection, 200 frames of N aircraft flying in pairs,
// with a red-black tree for the state, the voxels and the sets seen.
// A Rust translation of Are We Fast Yet's benchmarks/C++/src/cd.h
// (BSD-3-Clause, Purdue University and Apple, from WebKit's JetStream),
// changed to take its number of aircraft as an argument and print the
// collisions it counted. The tree's nodes live in a vector and name each other
// by index, as safe Rust needs for nodes that point to their parents, and
// AWFY's Vector is a `Vec`.

use std::cmp::Ordering;

const MIN_X: f64 = 0.0;
const MIN_Y: f64 = 0.0;
const MAX_X: f64 = 1000.0;
const MAX_Y: f64 = 1000.0;
const MIN_Z: f64 = 0.0;
const MAX_Z: f64 = 10.0;
const PROXIMITY_RADIUS: f64 = 1.0;
const GOOD_VOXEL_SIZE: f64 = PROXIMITY_RADIUS * 2.0;

#[derive(Clone, Copy)]
struct Vector2D {
    x: f64,
    y: f64,
}

fn compare_numbers(a: f64, b: f64) -> Ordering {
    if a == b {
        return Ordering::Equal;
    }
    if a < b {
        return Ordering::Less;
    }
    if a > b {
        return Ordering::Greater;
    }
    // We say that NaN is smaller than non-NaN.
    if a == a {
        return Ordering::Greater;
    }
    Ordering::Less
}

impl Vector2D {
    fn plus(self, other: Vector2D) -> Vector2D {
        Vector2D {
            x: self.x + other.x,
            y: self.y + other.y,
        }
    }

    fn minus(self, other: Vector2D) -> Vector2D {
        Vector2D {
            x: self.x - other.x,
            y: self.y - other.y,
        }
    }
}

// The order of AWFY's `compareTo`, which `RedBlackTree` keys need.
trait Compare {
    fn compare_to(&self, other: &Self) -> Ordering;
}

impl Compare for Vector2D {
    fn compare_to(&self, other: &Vector2D) -> Ordering {
        compare_numbers(self.x, other.x).then_with(|| compare_numbers(self.y, other.y))
    }
}

#[derive(Clone, Copy, Default)]
struct Vector3D {
    x: f64,
    y: f64,
    z: f64,
}

impl Vector3D {
    fn plus(self, other: Vector3D) -> Vector3D {
        Vector3D {
            x: self.x + other.x,
            y: self.y + other.y,
            z: self.z + other.z,
        }
    }

    fn minus(self, other: Vector3D) -> Vector3D {
        Vector3D {
            x: self.x - other.x,
            y: self.y - other.y,
            z: self.z - other.z,
        }
    }

    fn dot(self, other: Vector3D) -> f64 {
        self.x * other.x + self.y * other.y + self.z * other.z
    }

    fn squared_magnitude(self) -> f64 {
        self.dot(self)
    }

    fn magnitude(self) -> f64 {
        self.squared_magnitude().sqrt()
    }

    fn times(self, amount: f64) -> Vector3D {
        Vector3D {
            x: self.x * amount,
            y: self.y * amount,
            z: self.z * amount,
        }
    }
}

// --- the red-black tree, as AWFY's ------------------------------------------

#[derive(Clone, Copy, PartialEq)]
enum Color {
    Red,
    Black,
}

const NIL: usize = usize::MAX;

struct Node<K, V> {
    key: K,
    value: V,
    left: usize,
    right: usize,
    parent: usize,
    color: Color,
}

struct RedBlackTree<K, V> {
    nodes: Vec<Node<K, V>>,
    free: Vec<usize>,
    root: usize,
}

impl<K: Compare + Copy, V: Default> RedBlackTree<K, V> {
    fn new() -> Self {
        RedBlackTree {
            nodes: Vec::new(),
            free: Vec::new(),
            root: NIL,
        }
    }

    fn color(&self, x: usize) -> Color {
        if x == NIL {
            Color::Black
        } else {
            self.nodes[x].color
        }
    }

    fn tree_minimum(&self, mut x: usize) -> usize {
        while self.nodes[x].left != NIL {
            x = self.nodes[x].left;
        }
        x
    }

    fn successor(&self, mut x: usize) -> usize {
        if self.nodes[x].right != NIL {
            return self.tree_minimum(self.nodes[x].right);
        }
        let mut y = self.nodes[x].parent;
        while y != NIL && x == self.nodes[y].right {
            x = y;
            y = self.nodes[y].parent;
        }
        y
    }

    fn find_node(&self, key: &K) -> usize {
        let mut current = self.root;
        while current != NIL {
            match key.compare_to(&self.nodes[current].key) {
                Ordering::Equal => return current,
                Ordering::Less => current = self.nodes[current].left,
                Ordering::Greater => current = self.nodes[current].right,
            }
        }
        NIL
    }

    fn get(&self, key: &K) -> Option<&V> {
        match self.find_node(key) {
            NIL => None,
            node => Some(&self.nodes[node].value),
        }
    }

    fn get_mut(&mut self, key: &K) -> Option<&mut V> {
        match self.find_node(key) {
            NIL => None,
            node => Some(&mut self.nodes[node].value),
        }
    }

    // Each key and value in order.
    fn for_each(&self, mut f: impl FnMut(&K, &V)) {
        if self.root == NIL {
            return;
        }
        let mut current = self.tree_minimum(self.root);
        while current != NIL {
            f(&self.nodes[current].key, &self.nodes[current].value);
            current = self.successor(current);
        }
    }

    // Each key and value in order, the values taken out of the tree.
    fn take_each(&mut self, mut f: impl FnMut(K, V)) {
        if self.root == NIL {
            return;
        }
        let mut current = self.tree_minimum(self.root);
        while current != NIL {
            let node = &mut self.nodes[current];
            f(node.key, std::mem::take(&mut node.value));
            current = self.successor(current);
        }
    }

    fn left_rotate(&mut self, x: usize) {
        let y = self.nodes[x].right;
        // Turn y's left subtree into x's right subtree.
        let y_left = self.nodes[y].left;
        self.nodes[x].right = y_left;
        if y_left != NIL {
            self.nodes[y_left].parent = x;
        }
        // Link x's parent to y.
        let x_parent = self.nodes[x].parent;
        self.nodes[y].parent = x_parent;
        if x_parent == NIL {
            self.root = y;
        } else if x == self.nodes[x_parent].left {
            self.nodes[x_parent].left = y;
        } else {
            self.nodes[x_parent].right = y;
        }
        // Put x on y's left.
        self.nodes[y].left = x;
        self.nodes[x].parent = y;
    }

    fn right_rotate(&mut self, y: usize) {
        let x = self.nodes[y].left;
        // Turn x's right subtree into y's left subtree.
        let x_right = self.nodes[x].right;
        self.nodes[y].left = x_right;
        if x_right != NIL {
            self.nodes[x_right].parent = y;
        }
        // Link y's parent to x.
        let y_parent = self.nodes[y].parent;
        self.nodes[x].parent = y_parent;
        if y_parent == NIL {
            self.root = x;
        } else if y == self.nodes[y_parent].left {
            self.nodes[y_parent].left = x;
        } else {
            self.nodes[y_parent].right = x;
        }
        self.nodes[x].right = y;
        self.nodes[y].parent = x;
    }

    fn put(&mut self, key: K, value: V) -> Option<V> {
        let mut y = NIL;
        let mut x = self.root;
        while x != NIL {
            y = x;
            match key.compare_to(&self.nodes[x].key) {
                Ordering::Less => x = self.nodes[x].left,
                Ordering::Greater => x = self.nodes[x].right,
                Ordering::Equal => {
                    return Some(std::mem::replace(&mut self.nodes[x].value, value));
                }
            }
        }
        let node = Node {
            key,
            value,
            left: NIL,
            right: NIL,
            parent: y,
            color: Color::Red,
        };
        let z = match self.free.pop() {
            Some(slot) => {
                self.nodes[slot] = node;
                slot
            }
            None => {
                self.nodes.push(node);
                self.nodes.len() - 1
            }
        };
        if y == NIL {
            self.root = z;
        } else if key.compare_to(&self.nodes[y].key) == Ordering::Less {
            self.nodes[y].left = z;
        } else {
            self.nodes[y].right = z;
        }

        let mut x = z;
        while x != self.root && self.color(self.nodes[x].parent) == Color::Red {
            let parent = self.nodes[x].parent;
            let grandparent = self.nodes[parent].parent;
            if parent == self.nodes[grandparent].left {
                let uncle = self.nodes[grandparent].right;
                if self.color(uncle) == Color::Red {
                    // Case 1
                    self.nodes[parent].color = Color::Black;
                    self.nodes[uncle].color = Color::Black;
                    self.nodes[grandparent].color = Color::Red;
                    x = grandparent;
                } else {
                    if x == self.nodes[parent].right {
                        // Case 2
                        x = parent;
                        self.left_rotate(x);
                    }
                    // Case 3
                    let parent = self.nodes[x].parent;
                    let grandparent = self.nodes[parent].parent;
                    self.nodes[parent].color = Color::Black;
                    self.nodes[grandparent].color = Color::Red;
                    self.right_rotate(grandparent);
                }
            } else {
                // Same as "then" clause with "right" and "left" exchanged.
                let uncle = self.nodes[grandparent].left;
                if self.color(uncle) == Color::Red {
                    // Case 1
                    self.nodes[parent].color = Color::Black;
                    self.nodes[uncle].color = Color::Black;
                    self.nodes[grandparent].color = Color::Red;
                    x = grandparent;
                } else {
                    if x == self.nodes[parent].left {
                        // Case 2
                        x = parent;
                        self.right_rotate(x);
                    }
                    // Case 3
                    let parent = self.nodes[x].parent;
                    let grandparent = self.nodes[parent].parent;
                    self.nodes[parent].color = Color::Black;
                    self.nodes[grandparent].color = Color::Red;
                    self.left_rotate(grandparent);
                }
            }
        }
        let root = self.root;
        self.nodes[root].color = Color::Black;
        None
    }

    fn remove(&mut self, key: &K) -> Option<V> {
        let z = self.find_node(key);
        if z == NIL {
            return None;
        }

        // y is the node to be unlinked from the tree.
        let y = if self.nodes[z].left == NIL || self.nodes[z].right == NIL {
            z
        } else {
            self.successor(z)
        };
        // x is the child of y which might replace y in the tree; it may be NIL.
        let x = if self.nodes[y].left != NIL {
            self.nodes[y].left
        } else {
            self.nodes[y].right
        };
        let y_parent = self.nodes[y].parent;
        if x != NIL {
            self.nodes[x].parent = y_parent;
        }
        let x_parent = y_parent;
        if y_parent == NIL {
            self.root = x;
        } else if y == self.nodes[y_parent].left {
            self.nodes[y_parent].left = x;
        } else {
            self.nodes[y_parent].right = x;
        }

        if y != z {
            if self.nodes[y].color == Color::Black {
                self.remove_fixup(x, x_parent);
            }
            let (z_parent, z_left, z_right, z_color) = {
                let node = &self.nodes[z];
                (node.parent, node.left, node.right, node.color)
            };
            let node = &mut self.nodes[y];
            node.parent = z_parent;
            node.color = z_color;
            node.left = z_left;
            node.right = z_right;
            if z_left != NIL {
                self.nodes[z_left].parent = y;
            }
            if z_right != NIL {
                self.nodes[z_right].parent = y;
            }
            if z_parent != NIL {
                if self.nodes[z_parent].left == z {
                    self.nodes[z_parent].left = y;
                } else {
                    self.nodes[z_parent].right = y;
                }
            } else {
                self.root = y;
            }
        } else if self.nodes[y].color == Color::Black {
            self.remove_fixup(x, x_parent);
        }

        self.free.push(z);
        Some(std::mem::take(&mut self.nodes[z].value))
    }

    fn remove_fixup(&mut self, mut x: usize, mut x_parent: usize) {
        while x != self.root && self.color(x) == Color::Black {
            if x == self.nodes[x_parent].left {
                // The text points out that w cannot be NIL. The reason is not
                // obvious from simply looking at the code; it comes about
                // from the properties of the red-black tree.
                let mut w = self.nodes[x_parent].right;
                if self.nodes[w].color == Color::Red {
                    // Case 1
                    self.nodes[w].color = Color::Black;
                    self.nodes[x_parent].color = Color::Red;
                    self.left_rotate(x_parent);
                    w = self.nodes[x_parent].right;
                }
                if self.color(self.nodes[w].left) == Color::Black
                    && self.color(self.nodes[w].right) == Color::Black
                {
                    // Case 2
                    self.nodes[w].color = Color::Red;
                    x = x_parent;
                    x_parent = self.nodes[x].parent;
                } else {
                    if self.color(self.nodes[w].right) == Color::Black {
                        // Case 3
                        let w_left = self.nodes[w].left;
                        self.nodes[w_left].color = Color::Black;
                        self.nodes[w].color = Color::Red;
                        self.right_rotate(w);
                        w = self.nodes[x_parent].right;
                    }
                    // Case 4
                    self.nodes[w].color = self.nodes[x_parent].color;
                    self.nodes[x_parent].color = Color::Black;
                    let w_right = self.nodes[w].right;
                    if w_right != NIL {
                        self.nodes[w_right].color = Color::Black;
                    }
                    self.left_rotate(x_parent);
                    x = self.root;
                    x_parent = self.nodes[x].parent;
                }
            } else {
                // Same as "then" clause with "right" and "left" exchanged.
                let mut w = self.nodes[x_parent].left;
                if self.nodes[w].color == Color::Red {
                    // Case 1
                    self.nodes[w].color = Color::Black;
                    self.nodes[x_parent].color = Color::Red;
                    self.right_rotate(x_parent);
                    w = self.nodes[x_parent].left;
                }
                if self.color(self.nodes[w].right) == Color::Black
                    && self.color(self.nodes[w].left) == Color::Black
                {
                    // Case 2
                    self.nodes[w].color = Color::Red;
                    x = x_parent;
                    x_parent = self.nodes[x].parent;
                } else {
                    if self.color(self.nodes[w].left) == Color::Black {
                        // Case 3
                        let w_right = self.nodes[w].right;
                        self.nodes[w_right].color = Color::Black;
                        self.nodes[w].color = Color::Red;
                        self.left_rotate(w);
                        w = self.nodes[x_parent].left;
                    }
                    // Case 4
                    self.nodes[w].color = self.nodes[x_parent].color;
                    self.nodes[x_parent].color = Color::Black;
                    let w_left = self.nodes[w].left;
                    if w_left != NIL {
                        self.nodes[w_left].color = Color::Black;
                    }
                    self.right_rotate(x_parent);
                    x = self.root;
                    x_parent = self.nodes[x].parent;
                }
            }
        }
        if x != NIL {
            self.nodes[x].color = Color::Black;
        }
    }
}

// --- the detector -------------------------------------------------------------

#[derive(Clone, Copy, PartialEq)]
struct CallSign(i32);

impl Compare for CallSign {
    fn compare_to(&self, other: &CallSign) -> Ordering {
        self.0.cmp(&other.0)
    }
}

#[derive(Clone, Copy)]
struct Motion {
    callsign: CallSign,
    pos_one: Vector3D,
    pos_two: Vector3D,
}

#[allow(dead_code)]
struct Collision {
    aircraft_a: CallSign,
    aircraft_b: CallSign,
    position: Vector3D,
}

struct Aircraft {
    callsign: CallSign,
    position: Vector3D,
}

impl Motion {
    fn delta(&self) -> Vector3D {
        self.pos_two.minus(self.pos_one)
    }

    // Where the two aircraft come within the proximity radius of each other
    // during the frame, if they do.
    fn find_intersection(&self, other: &Motion) -> Option<Vector3D> {
        let init1 = self.pos_one;
        let init2 = other.pos_one;
        let vec1 = self.delta();
        let vec2 = other.delta();
        let radius = PROXIMITY_RADIUS;

        // The two points move along their segments at constant speed; look
        // for the times v at which their distance is the radius, solving
        // 0 = c + bv + av^2.
        let a = vec2.minus(vec1).squared_magnitude();
        if a != 0.0 {
            let b = 2.0 * init1.minus(init2).dot(vec1.minus(vec2));
            let c = -radius * radius + init2.minus(init1).squared_magnitude();
            let discr = b * b - 4.0 * a * c;
            if discr < 0.0 {
                return None;
            }

            let v1 = (-b - discr.sqrt()) / (2.0 * a);
            let v2 = (-b + discr.sqrt()) / (2.0 * a);

            if v1 <= v2
                && ((v1 <= 1.0 && 1.0 <= v2)
                    || (v1 <= 0.0 && 0.0 <= v2)
                    || (0.0 <= v1 && v2 <= 1.0))
            {
                // A collision that started before this frame is reported at
                // its start, and one that started during it at that moment.
                let v = if v1 <= 0.0 { 0.0 } else { v1 };
                let result1 = init1.plus(vec1.times(v));
                let result2 = init2.plus(vec2.times(v));
                let result = result1.plus(result2).times(0.5);
                if result.x >= MIN_X
                    && result.x <= MAX_X
                    && result.y >= MIN_Y
                    && result.y <= MAX_Y
                    && result.z >= MIN_Z
                    && result.z <= MAX_Z
                {
                    return Some(result);
                }
            }
            return None;
        }

        // The planes keep the same distance all the time: take it at the
        // start.
        let dist = init2.minus(init1).magnitude();
        if dist <= radius {
            return Some(init1.plus(init2).times(0.5));
        }
        None
    }
}

const HORIZONTAL: Vector2D = Vector2D {
    x: GOOD_VOXEL_SIZE,
    y: 0.0,
};
const VERTICAL: Vector2D = Vector2D {
    x: 0.0,
    y: GOOD_VOXEL_SIZE,
};

type VoxelMap = RedBlackTree<Vector2D, Vec<Motion>>;

fn is_in_voxel(voxel: Vector2D, motion: &Motion) -> bool {
    if voxel.x > MAX_X || voxel.x < MIN_X || voxel.y > MAX_Y || voxel.y < MIN_Y {
        return false;
    }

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

    let mut low_x = (v_x - r - x0) / xv;
    let mut high_x = (v_x + v_s + r - x0) / xv;
    if xv < 0.0 {
        std::mem::swap(&mut low_x, &mut high_x);
    }

    let mut low_y = (v_y - r - y0) / yv;
    let mut high_y = (v_y + v_s + r - y0) / yv;
    if yv < 0.0 {
        std::mem::swap(&mut low_y, &mut high_y);
    }

    ((xv == 0.0 && v_x <= x0 + r && x0 - r <= v_x + v_s) // no motion in x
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
            || (low_x <= low_y && high_y <= high_x))
}

fn put_into_map(voxel_map: &mut VoxelMap, voxel: Vector2D, motion: &Motion) {
    match voxel_map.get_mut(&voxel) {
        Some(array) => array.push(*motion),
        None => {
            voxel_map.put(voxel, vec![*motion]);
        }
    }
}

fn recurse(
    voxel_map: &mut VoxelMap,
    seen: &mut RedBlackTree<Vector2D, bool>,
    next_voxel: Vector2D,
    motion: &Motion,
) {
    if !is_in_voxel(next_voxel, motion) {
        return;
    }
    if seen.put(next_voxel, true) == Some(true) {
        return;
    }
    put_into_map(voxel_map, next_voxel, motion);

    recurse(voxel_map, seen, next_voxel.minus(HORIZONTAL), motion);
    recurse(voxel_map, seen, next_voxel.plus(HORIZONTAL), motion);
    recurse(voxel_map, seen, next_voxel.minus(VERTICAL), motion);
    recurse(voxel_map, seen, next_voxel.plus(VERTICAL), motion);
    recurse(
        voxel_map,
        seen,
        next_voxel.minus(HORIZONTAL).minus(VERTICAL),
        motion,
    );
    recurse(
        voxel_map,
        seen,
        next_voxel.minus(HORIZONTAL).plus(VERTICAL),
        motion,
    );
    recurse(
        voxel_map,
        seen,
        next_voxel.plus(HORIZONTAL).minus(VERTICAL),
        motion,
    );
    recurse(
        voxel_map,
        seen,
        next_voxel.plus(HORIZONTAL).plus(VERTICAL),
        motion,
    );
}

fn voxel_hash(position: Vector3D) -> Vector2D {
    let x_div = (position.x / GOOD_VOXEL_SIZE) as i32;
    let y_div = (position.y / GOOD_VOXEL_SIZE) as i32;
    let mut x = GOOD_VOXEL_SIZE * x_div as f64;
    let mut y = GOOD_VOXEL_SIZE * y_div as f64;
    if position.x < 0.0 {
        x -= GOOD_VOXEL_SIZE;
    }
    if position.y < 0.0 {
        y -= GOOD_VOXEL_SIZE;
    }
    Vector2D { x, y }
}

fn draw_motion_on_voxel_map(voxel_map: &mut VoxelMap, motion: &Motion) {
    let mut seen = RedBlackTree::new();
    recurse(voxel_map, &mut seen, voxel_hash(motion.pos_one), motion);
}

// The voxels that more than one aircraft passes through, each with the
// motions that do.
fn reduce_collision_set(motions: &[Motion]) -> Vec<Vec<Motion>> {
    let mut voxel_map = RedBlackTree::new();
    for motion in motions {
        draw_motion_on_voxel_map(&mut voxel_map, motion);
    }
    let mut result = Vec::new();
    voxel_map.take_each(|_, motions| {
        if motions.len() > 1 {
            result.push(motions);
        }
    });
    result
}

struct CollisionDetector {
    state: RedBlackTree<CallSign, Vector3D>,
}

impl CollisionDetector {
    fn handle_new_frame(&mut self, frame: &[Aircraft]) -> Vec<Collision> {
        let mut motions = Vec::new();
        let mut seen = RedBlackTree::new();

        for aircraft in frame {
            let old_position = self.state.put(aircraft.callsign, aircraft.position);
            let new_position = aircraft.position;
            seen.put(aircraft.callsign, true);
            motions.push(Motion {
                callsign: aircraft.callsign,
                // Treat newly introduced aircraft as if they were stationary.
                pos_one: old_position.unwrap_or(new_position),
                pos_two: new_position,
            });
        }

        let mut to_remove = Vec::new();
        self.state.for_each(|callsign, _| {
            if seen.get(callsign) != Some(&true) {
                to_remove.push(*callsign);
            }
        });
        for callsign in &to_remove {
            self.state.remove(callsign);
        }

        let all_reduced = reduce_collision_set(&motions);
        let mut collisions = Vec::new();
        for reduced in &all_reduced {
            for i in 0..reduced.len() {
                let motion1 = &reduced[i];
                for motion2 in &reduced[i + 1..] {
                    if let Some(position) = motion1.find_intersection(motion2) {
                        collisions.push(Collision {
                            aircraft_a: motion1.callsign,
                            aircraft_b: motion2.callsign,
                            position,
                        });
                    }
                }
            }
        }
        collisions
    }
}

// --- the simulator ------------------------------------------------------------

struct Simulator {
    aircraft: Vec<CallSign>,
}

impl Simulator {
    fn new(num_aircraft: i32) -> Self {
        Simulator {
            aircraft: (0..num_aircraft).map(CallSign).collect(),
        }
    }

    fn simulate(&self, time: f64) -> Vec<Aircraft> {
        let mut frame = Vec::new();
        for i in (0..self.aircraft.len()).step_by(2) {
            frame.push(Aircraft {
                callsign: self.aircraft[i],
                position: Vector3D {
                    x: time,
                    y: time.cos() * 2.0 + i as f64 * 3.0,
                    z: 10.0,
                },
            });
            frame.push(Aircraft {
                callsign: self.aircraft[i + 1],
                position: Vector3D {
                    x: time,
                    y: time.sin() * 2.0 + i as f64 * 3.0,
                    z: 10.0,
                },
            });
        }
        frame
    }
}

fn benchmark(num_aircrafts: i32) -> usize {
    let num_frames = 200;
    let simulator = Simulator::new(num_aircrafts);
    let mut detector = CollisionDetector {
        state: RedBlackTree::new(),
    };
    let mut actual_collisions = 0;
    for i in 0..num_frames {
        let time = i as f64 / 10.0;
        let collisions = detector.handle_new_frame(&simulator.simulate(time));
        actual_collisions += collisions.len();
    }
    actual_collisions
}

// AWFY's expected count for its sizes, where it has one.
fn expected_collisions(num_aircrafts: i32) -> Option<usize> {
    match num_aircrafts {
        1000 => Some(14484),
        500 => Some(14484),
        250 => Some(10830),
        200 => Some(8655),
        100 => Some(4305),
        10 => Some(390),
        2 => Some(42),
        _ => None,
    }
}

fn main() {
    let num_aircrafts: i32 = match std::env::args().nth(1).and_then(|a| a.parse().ok()) {
        Some(n) if n > 0 && n % 2 == 0 => n,
        _ => {
            eprintln!("usage: cd EVEN-NUMBER-OF-AIRCRAFT");
            std::process::exit(2);
        }
    };
    let collisions = benchmark(num_aircrafts);
    println!("{collisions} collisions");
    match expected_collisions(num_aircrafts) {
        None => println!("no count to check against"),
        Some(expected) if expected == collisions => println!("as expected"),
        Some(expected) => {
            println!("expected {expected}");
            std::process::exit(1);
        }
    }
}
