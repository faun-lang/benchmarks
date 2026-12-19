// CD: aircraft collision detection, 200 frames of N aircraft flying in pairs,
// with a red-black tree for the state, the voxels and the sets seen.
// This repo's Zig, after Are We Fast Yet's benchmarks/C++/src/cd.h
// (BSD-3-Clause, Purdue University and Apple, from WebKit's JetStream),
// changed to take its number of aircraft as an argument and print the
// collisions it counted. AWFY's templates become a generic tree whose key,
// value and comparison are known when it compiles, and its Vector an
// `ArrayList`.

const std = @import("std");
const Allocator = std.mem.Allocator;

const min_x = 0.0;
const min_y = 0.0;
const max_x = 1000.0;
const max_y = 1000.0;
const min_z = 0.0;
const max_z = 10.0;
const proximity_radius = 1.0;
const good_voxel_size = proximity_radius * 2.0;

fn compareNumbers(a: f64, b: f64) i32 {
    if (a == b) return 0;
    if (a < b) return -1;
    if (a > b) return 1;
    // We say that NaN is smaller than non-NaN.
    if (a == a) return 1;
    return -1;
}

const Vector2D = struct {
    x: f64,
    y: f64,

    fn plus(a: Vector2D, b: Vector2D) Vector2D {
        return .{ .x = a.x + b.x, .y = a.y + b.y };
    }

    fn minus(a: Vector2D, b: Vector2D) Vector2D {
        return .{ .x = a.x - b.x, .y = a.y - b.y };
    }

    fn compare(a: Vector2D, b: Vector2D) i32 {
        const result = compareNumbers(a.x, b.x);
        if (result != 0) return result;
        return compareNumbers(a.y, b.y);
    }
};

const Vector3D = struct {
    x: f64,
    y: f64,
    z: f64,

    fn plus(a: Vector3D, b: Vector3D) Vector3D {
        return .{ .x = a.x + b.x, .y = a.y + b.y, .z = a.z + b.z };
    }

    fn minus(a: Vector3D, b: Vector3D) Vector3D {
        return .{ .x = a.x - b.x, .y = a.y - b.y, .z = a.z - b.z };
    }

    fn dot(a: Vector3D, b: Vector3D) f64 {
        return a.x * b.x + a.y * b.y + a.z * b.z;
    }

    fn squaredMagnitude(a: Vector3D) f64 {
        return a.dot(a);
    }

    fn magnitude(a: Vector3D) f64 {
        return @sqrt(a.squaredMagnitude());
    }

    fn times(a: Vector3D, k: f64) Vector3D {
        return .{ .x = a.x * k, .y = a.y * k, .z = a.z * k };
    }
};

const CallSign = i32;

const Motion = struct {
    callsign: CallSign,
    pos_one: Vector3D,
    pos_two: Vector3D,
};

const Aircraft = struct {
    callsign: CallSign,
    position: Vector3D,
};

const Collision = struct {
    aircraft_a: CallSign,
    aircraft_b: CallSign,
    position: Vector3D,
};

const Motions = std.ArrayList(Motion);

// --- the red-black tree, as AWFY's ------------------------------------------

fn compareCallsigns(a: CallSign, b: CallSign) i32 {
    return if (a == b) 0 else if (a < b) -1 else 1;
}

fn RedBlackTree(comptime K: type, comptime V: type, comptime compare: fn (K, K) i32) type {
    return struct {
        const Tree = @This();
        const Color = enum { red, black };

        const Node = struct {
            key: K,
            value: V,
            left: ?*Node = null,
            right: ?*Node = null,
            parent: ?*Node = null,
            color: Color,

            fn minimum(start: *Node) *Node {
                var x = start;
                while (x.left) |left| x = left;
                return x;
            }

            fn successor(start: *Node) ?*Node {
                if (start.right) |right| return right.minimum();
                var x = start;
                var y = x.parent;
                while (y) |p| {
                    if (x != p.right) break;
                    x = p;
                    y = p.parent;
                }
                return y;
            }
        };

        root: ?*Node = null,

        fn freeNodes(gpa: Allocator, node: ?*Node) void {
            const n = node orelse return;
            freeNodes(gpa, n.left);
            freeNodes(gpa, n.right);
            gpa.destroy(n);
        }

        fn deinit(tree: *Tree, gpa: Allocator) void {
            freeNodes(gpa, tree.root);
        }

        fn first(tree: *Tree) ?*Node {
            const root = tree.root orelse return null;
            return root.minimum();
        }

        fn leftRotate(tree: *Tree, x: *Node) void {
            const y = x.right.?;
            // Turn y's left subtree into x's right subtree.
            x.right = y.left;
            if (y.left) |l| l.parent = x;
            // Link x's parent to y.
            y.parent = x.parent;
            if (x.parent) |p| {
                if (x == p.left) p.left = y else p.right = y;
            } else {
                tree.root = y;
            }
            // Put x on y's left.
            y.left = x;
            x.parent = y;
        }

        fn rightRotate(tree: *Tree, y: *Node) void {
            const x = y.left.?;
            // Turn x's right subtree into y's left subtree.
            y.left = x.right;
            if (x.right) |r| r.parent = y;
            // Link y's parent to x.
            x.parent = y.parent;
            if (y.parent) |p| {
                if (y == p.left) p.left = x else p.right = x;
            } else {
                tree.root = x;
            }
            x.right = y;
            y.parent = x;
        }

        // Sets `key` to `value`. Returns the old value if it was there before.
        fn put(tree: *Tree, gpa: Allocator, key: K, value: V) !?V {
            var y: ?*Node = null;
            var cursor = tree.root;
            while (cursor) |x| {
                y = x;
                const comparison = compare(key, x.key);
                if (comparison < 0) {
                    cursor = x.left;
                } else if (comparison > 0) {
                    cursor = x.right;
                } else {
                    const old = x.value;
                    x.value = value;
                    return old;
                }
            }
            const z = try gpa.create(Node);
            z.* = .{ .key = key, .value = value, .parent = y, .color = .red };
            if (y) |p| {
                if (compare(key, p.key) < 0) p.left = z else p.right = z;
            } else {
                tree.root = z;
            }

            var x = z;
            while (x != tree.root and x.parent.?.color == .red) {
                const parent = x.parent.?;
                const grandparent = parent.parent.?;
                if (parent == grandparent.left) {
                    const u = grandparent.right;
                    if (u != null and u.?.color == .red) {
                        // Case 1
                        parent.color = .black;
                        u.?.color = .black;
                        grandparent.color = .red;
                        x = grandparent;
                    } else {
                        if (x == parent.right) {
                            // Case 2
                            x = parent;
                            tree.leftRotate(x);
                        }
                        // Case 3
                        x.parent.?.color = .black;
                        x.parent.?.parent.?.color = .red;
                        tree.rightRotate(x.parent.?.parent.?);
                    }
                } else {
                    // Same as "then" clause with "right" and "left" exchanged.
                    const u = grandparent.left;
                    if (u != null and u.?.color == .red) {
                        // Case 1
                        parent.color = .black;
                        u.?.color = .black;
                        grandparent.color = .red;
                        x = grandparent;
                    } else {
                        if (x == parent.left) {
                            // Case 2
                            x = parent;
                            tree.rightRotate(x);
                        }
                        // Case 3
                        x.parent.?.color = .black;
                        x.parent.?.parent.?.color = .red;
                        tree.leftRotate(x.parent.?.parent.?);
                    }
                }
            }
            tree.root.?.color = .black;
            return null;
        }

        fn findNode(tree: *Tree, key: K) ?*Node {
            var current = tree.root;
            while (current) |node| {
                const comparison = compare(key, node.key);
                if (comparison == 0) return node;
                current = if (comparison < 0) node.left else node.right;
            }
            return null;
        }

        fn get(tree: *Tree, key: K) ?*V {
            const node = tree.findNode(key) orelse return null;
            return &node.value;
        }

        fn isBlack(node: ?*Node) bool {
            const n = node orelse return true;
            return n.color == .black;
        }

        fn removeFixup(tree: *Tree, start: ?*Node, start_parent: ?*Node) void {
            var x = start;
            var x_parent = start_parent;
            while (x != tree.root and isBlack(x)) {
                const xp = x_parent.?;
                if (x == xp.left) {
                    // The text points out that w cannot be null. The reason is not
                    // obvious from simply looking at the code; it comes about from
                    // the properties of the red-black tree.
                    var w = xp.right.?;
                    if (w.color == .red) {
                        // Case 1
                        w.color = .black;
                        xp.color = .red;
                        tree.leftRotate(xp);
                        w = xp.right.?;
                    }
                    if (isBlack(w.left) and isBlack(w.right)) {
                        // Case 2
                        w.color = .red;
                        x = xp;
                        x_parent = xp.parent;
                    } else {
                        if (isBlack(w.right)) {
                            // Case 3
                            w.left.?.color = .black;
                            w.color = .red;
                            tree.rightRotate(w);
                            w = xp.right.?;
                        }
                        // Case 4
                        w.color = xp.color;
                        xp.color = .black;
                        if (w.right) |r| r.color = .black;
                        tree.leftRotate(xp);
                        x = tree.root;
                        x_parent = x.?.parent;
                    }
                } else {
                    // Same as "then" clause with "right" and "left" exchanged.
                    var w = xp.left.?;
                    if (w.color == .red) {
                        // Case 1
                        w.color = .black;
                        xp.color = .red;
                        tree.rightRotate(xp);
                        w = xp.left.?;
                    }
                    if (isBlack(w.right) and isBlack(w.left)) {
                        // Case 2
                        w.color = .red;
                        x = xp;
                        x_parent = xp.parent;
                    } else {
                        if (isBlack(w.left)) {
                            // Case 3
                            w.right.?.color = .black;
                            w.color = .red;
                            tree.leftRotate(w);
                            w = xp.left.?;
                        }
                        // Case 4
                        w.color = xp.color;
                        xp.color = .black;
                        if (w.left) |l| l.color = .black;
                        tree.rightRotate(xp);
                        x = tree.root;
                        x_parent = x.?.parent;
                    }
                }
            }
            if (x) |n| n.color = .black;
        }

        fn remove(tree: *Tree, gpa: Allocator, key: K) void {
            const z = tree.findNode(key) orelse return;

            // y is the node to be unlinked from the tree.
            const y = if (z.left == null or z.right == null) z else z.successor().?;
            // x is the child of y which might replace y in the tree; it may be null.
            const x = if (y.left != null) y.left else y.right;
            const x_parent = y.parent;
            if (x) |n| n.parent = y.parent;
            if (y.parent) |p| {
                if (y == p.left) p.left = x else p.right = x;
            } else {
                tree.root = x;
            }

            if (y != z) {
                if (y.color == .black) tree.removeFixup(x, x_parent);
                y.parent = z.parent;
                y.color = z.color;
                y.left = z.left;
                y.right = z.right;
                if (z.left) |l| l.parent = y;
                if (z.right) |r| r.parent = y;
                if (z.parent) |p| {
                    if (p.left == z) p.left = y else p.right = y;
                } else {
                    tree.root = y;
                }
            } else if (y.color == .black) {
                tree.removeFixup(x, x_parent);
            }
            gpa.destroy(z);
        }
    };
}

const StateTree = RedBlackTree(CallSign, Vector3D, compareCallsigns);
const SeenCallsigns = RedBlackTree(CallSign, bool, compareCallsigns);
const SeenVoxels = RedBlackTree(Vector2D, bool, Vector2D.compare);
const VoxelMap = RedBlackTree(Vector2D, *Motions, Vector2D.compare);

// --- the detector -------------------------------------------------------------

// Where the two aircraft come within the proximity radius of each other
// during the frame, if they do.
fn findIntersection(one: *const Motion, other: *const Motion) ?Vector3D {
    const init1 = one.pos_one;
    const init2 = other.pos_one;
    const vec1 = one.pos_two.minus(one.pos_one);
    const vec2 = other.pos_two.minus(other.pos_one);
    const radius = proximity_radius;

    // The two points move along their segments at constant speed; look for
    // the times v at which their distance is the radius, solving
    // 0 = c + bv + av^2.
    const a = vec2.minus(vec1).squaredMagnitude();
    if (a != 0.0) {
        const b = 2.0 * init1.minus(init2).dot(vec1.minus(vec2));
        const c = -radius * radius + init2.minus(init1).squaredMagnitude();
        const discr = b * b - 4.0 * a * c;
        if (discr < 0.0) return null;

        const v1 = (-b - @sqrt(discr)) / (2.0 * a);
        const v2 = (-b + @sqrt(discr)) / (2.0 * a);

        if (v1 <= v2 and ((v1 <= 1.0 and 1.0 <= v2) or (v1 <= 0.0 and 0.0 <= v2) or
            (0.0 <= v1 and v2 <= 1.0)))
        {
            // A collision that started before this frame is reported at its
            // start, and one that started during it at that moment.
            const v = if (v1 <= 0.0) 0.0 else v1;
            const result1 = init1.plus(vec1.times(v));
            const result2 = init2.plus(vec2.times(v));
            const result = result1.plus(result2).times(0.5);
            if (result.x >= min_x and result.x <= max_x and result.y >= min_y and
                result.y <= max_y and result.z >= min_z and result.z <= max_z)
            {
                return result;
            }
        }
        return null;
    }

    // The planes keep the same distance all the time: take it at the start.
    const dist = init2.minus(init1).magnitude();
    if (dist <= radius) return init1.plus(init2).times(0.5);
    return null;
}

const horizontal: Vector2D = .{ .x = good_voxel_size, .y = 0.0 };
const vertical: Vector2D = .{ .x = 0.0, .y = good_voxel_size };

fn isInVoxel(voxel: Vector2D, motion: *const Motion) bool {
    if (voxel.x > max_x or voxel.x < min_x or voxel.y > max_y or voxel.y < min_y) return false;

    const init = motion.pos_one;
    const fin = motion.pos_two;

    const v_s = good_voxel_size;
    const r = proximity_radius / 2.0;

    const v_x = voxel.x;
    const x0 = init.x;
    const xv = fin.x - init.x;

    const v_y = voxel.y;
    const y0 = init.y;
    const yv = fin.y - init.y;

    var low_x = (v_x - r - x0) / xv;
    var high_x = (v_x + v_s + r - x0) / xv;
    if (xv < 0.0) std.mem.swap(f64, &low_x, &high_x);

    var low_y = (v_y - r - y0) / yv;
    var high_y = (v_y + v_s + r - y0) / yv;
    if (yv < 0.0) std.mem.swap(f64, &low_y, &high_y);

    return ((xv == 0.0 and v_x <= x0 + r and x0 - r <= v_x + v_s) // no motion in x
        or (low_x <= 1.0 and 1.0 <= high_x) or (low_x <= 0.0 and 0.0 <= high_x) or
            (0.0 <= low_x and high_x <= 1.0)) and
        ((yv == 0.0 and v_y <= y0 + r and y0 - r <= v_y + v_s) // no motion in y
            or ((low_y <= 1.0 and 1.0 <= high_y) or (low_y <= 0.0 and 0.0 <= high_y) or
                (0.0 <= low_y and high_y <= 1.0))) and
        (xv == 0.0 or yv == 0.0 or // no motion in x or y or both
            (low_y <= high_x and high_x <= high_y) or (low_y <= low_x and low_x <= high_y) or
            (low_x <= low_y and high_y <= high_x));
}

fn putIntoMap(gpa: Allocator, voxel_map: *VoxelMap, voxel: Vector2D, motion: *const Motion) !void {
    if (voxel_map.get(voxel)) |motions| {
        try motions.*.append(gpa, motion.*);
    } else {
        const array = try gpa.create(Motions);
        array.* = .empty;
        try array.append(gpa, motion.*);
        _ = try voxel_map.put(gpa, voxel, array);
    }
}

fn recurse(gpa: Allocator, voxel_map: *VoxelMap, seen: *SeenVoxels, next_voxel: Vector2D, motion: *const Motion) !void {
    if (!isInVoxel(next_voxel, motion)) return;
    if (try seen.put(gpa, next_voxel, true) != null) return;
    try putIntoMap(gpa, voxel_map, next_voxel, motion);

    try recurse(gpa, voxel_map, seen, next_voxel.minus(horizontal), motion);
    try recurse(gpa, voxel_map, seen, next_voxel.plus(horizontal), motion);
    try recurse(gpa, voxel_map, seen, next_voxel.minus(vertical), motion);
    try recurse(gpa, voxel_map, seen, next_voxel.plus(vertical), motion);
    try recurse(gpa, voxel_map, seen, next_voxel.minus(horizontal).minus(vertical), motion);
    try recurse(gpa, voxel_map, seen, next_voxel.minus(horizontal).plus(vertical), motion);
    try recurse(gpa, voxel_map, seen, next_voxel.plus(horizontal).minus(vertical), motion);
    try recurse(gpa, voxel_map, seen, next_voxel.plus(horizontal).plus(vertical), motion);
}

fn voxelHash(position: Vector3D) Vector2D {
    const x_div: i32 = @intFromFloat(position.x / good_voxel_size);
    const y_div: i32 = @intFromFloat(position.y / good_voxel_size);
    var x = good_voxel_size * @as(f64, @floatFromInt(x_div));
    var y = good_voxel_size * @as(f64, @floatFromInt(y_div));
    if (position.x < 0) x -= good_voxel_size;
    if (position.y < 0) y -= good_voxel_size;
    return .{ .x = x, .y = y };
}

fn drawMotionOnVoxelMap(gpa: Allocator, voxel_map: *VoxelMap, motion: *const Motion) !void {
    var seen: SeenVoxels = .{};
    defer seen.deinit(gpa);
    try recurse(gpa, voxel_map, &seen, voxelHash(motion.pos_one), motion);
}

// The voxels that more than one aircraft passes through, each with the
// motions that do.
fn reduceCollisionSet(gpa: Allocator, motions: []const Motion) !std.ArrayList(*Motions) {
    var voxel_map: VoxelMap = .{};
    defer voxel_map.deinit(gpa);
    for (motions) |*motion| try drawMotionOnVoxelMap(gpa, &voxel_map, motion);

    var result: std.ArrayList(*Motions) = .empty;
    var cursor = voxel_map.first();
    while (cursor) |node| : (cursor = node.successor()) {
        const set = node.value;
        if (set.items.len > 1) {
            try result.append(gpa, set);
        } else {
            set.deinit(gpa);
            gpa.destroy(set);
        }
    }
    return result;
}

const CollisionDetector = struct {
    state: StateTree = .{},

    fn handleNewFrame(detector: *CollisionDetector, gpa: Allocator, frame: []const Aircraft) !std.ArrayList(Collision) {
        var motions: Motions = .empty;
        defer motions.deinit(gpa);
        var seen: SeenCallsigns = .{};
        defer seen.deinit(gpa);

        for (frame) |aircraft| {
            const old = try detector.state.put(gpa, aircraft.callsign, aircraft.position);
            const new_position = aircraft.position;
            _ = try seen.put(gpa, aircraft.callsign, true);
            // Treat newly introduced aircraft as if they were stationary.
            const old_position = old orelse new_position;
            try motions.append(gpa, .{ .callsign = aircraft.callsign, .pos_one = old_position, .pos_two = new_position });
        }

        var to_remove: std.ArrayList(CallSign) = .empty;
        defer to_remove.deinit(gpa);
        var cursor = detector.state.first();
        while (cursor) |node| : (cursor = node.successor()) {
            const was_seen = seen.get(node.key);
            if (was_seen == null or !was_seen.?.*) try to_remove.append(gpa, node.key);
        }
        for (to_remove.items) |callsign| detector.state.remove(gpa, callsign);

        var all_reduced = try reduceCollisionSet(gpa, motions.items);
        defer all_reduced.deinit(gpa);
        var collisions: std.ArrayList(Collision) = .empty;
        for (all_reduced.items) |reduced| {
            for (reduced.items, 0..) |*motion1, i| {
                for (reduced.items[i + 1 ..]) |*motion2| {
                    if (findIntersection(motion1, motion2)) |collision| {
                        try collisions.append(gpa, .{
                            .aircraft_a = motion1.callsign,
                            .aircraft_b = motion2.callsign,
                            .position = collision,
                        });
                    }
                }
            }
            reduced.deinit(gpa);
            gpa.destroy(reduced);
        }
        return collisions;
    }
};

// --- the simulator ------------------------------------------------------------

fn simulate(gpa: Allocator, aircraft: []const CallSign, time: f64) !std.ArrayList(Aircraft) {
    var frame: std.ArrayList(Aircraft) = .empty;
    var i: usize = 0;
    while (i < aircraft.len) : (i += 2) {
        const offset = @as(f64, @floatFromInt(i)) * 3;
        try frame.append(gpa, .{
            .callsign = aircraft[i],
            .position = .{ .x = time, .y = @cos(time) * 2 + offset, .z = 10 },
        });
        try frame.append(gpa, .{
            .callsign = aircraft[i + 1],
            .position = .{ .x = time, .y = @sin(time) * 2 + offset, .z = 10 },
        });
    }
    return frame;
}

fn benchmark(gpa: Allocator, num_aircrafts: i32) !usize {
    const num_frames = 200;
    var aircraft: std.ArrayList(CallSign) = .empty;
    defer aircraft.deinit(gpa);
    var i: i32 = 0;
    while (i < num_aircrafts) : (i += 1) try aircraft.append(gpa, i);
    var detector: CollisionDetector = .{};
    defer detector.state.deinit(gpa);
    var actual_collisions: usize = 0;

    var frame_number: i32 = 0;
    while (frame_number < num_frames) : (frame_number += 1) {
        const time = @as(f64, @floatFromInt(frame_number)) / 10.0;
        var frame = try simulate(gpa, aircraft.items, time);
        defer frame.deinit(gpa);
        var collisions = try detector.handleNewFrame(gpa, frame.items);
        defer collisions.deinit(gpa);
        actual_collisions += collisions.items.len;
    }
    return actual_collisions;
}

// AWFY's expected count for its sizes, or null where it has none.
fn expectedCollisions(num_aircrafts: i32) ?usize {
    return switch (num_aircrafts) {
        1000 => 14484,
        500 => 14484,
        250 => 10830,
        200 => 8655,
        100 => 4305,
        10 => 390,
        2 => 42,
        else => null,
    };
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const num_aircrafts = try std.fmt.parseInt(i32, args.next() orelse return error.Usage, 10);
    const collisions = try benchmark(init.gpa, num_aircrafts);
    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("{d} collisions\n", .{collisions});
    if (expectedCollisions(num_aircrafts)) |expected| {
        if (collisions == expected) {
            try out.print("as expected\n", .{});
        } else {
            try out.print("expected {d}\n", .{expected});
            try out.flush();
            std.process.exit(1);
        }
    } else {
        try out.print("no count to check against\n", .{});
    }
    try out.flush();
}
