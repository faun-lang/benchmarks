// CD: detect aircraft that come within a mile of each other, testing only those that share a voxel.
const std = @import("std");

const frames = 100;
const width = 1000.0;
const height = 10.0;

const Vector = struct {
    x: f64,
    y: f64,
    z: f64,

    fn minus(v: Vector, w: Vector) Vector {
        return .{ .x = v.x - w.x, .y = v.y - w.y, .z = v.z - w.z };
    }

    fn dot(v: Vector, w: Vector) f64 {
        return v.x * w.x + v.y * w.y + v.z * w.z;
    }
};

const Aircraft = struct { position: Vector, velocity: Vector };

const Voxel = struct { x: i64, y: i64 };

const Motion = struct {
    from: Vector,
    to: Vector,

    // Whether the motion passes within half a mile of the voxel, seen from above.
    fn touches(m: Motion, v: Voxel) bool {
        const x = between(@floatFromInt(2 * v.x), m.from.x, m.to.x - m.from.x);
        const y = between(@floatFromInt(2 * v.y), m.from.y, m.to.y - m.from.y);
        return @max(x.first, y.first, 0) <= @min(x.last, y.last, 1);
    }

    // Whether the two aircraft come within a mile of each other during their motions.
    fn collides(m: Motion, o: Motion) bool {
        const p = o.from.minus(m.from);
        const w = o.to.minus(o.from).minus(m.to.minus(m.from));
        const a = w.dot(w);
        const b = 2 * p.dot(w);
        const c = p.dot(p) - 1;
        if (a == 0) return c <= 0;
        const discriminant = b * b - 4 * a * c;
        if (discriminant < 0) return false;
        const root = @sqrt(discriminant);
        return (-b - root) / (2 * a) <= 1 and (-b + root) / (2 * a) >= 0;
    }
};

// The times from 0 to 1 at which a point moving from `from` by `by` is within
// half a mile of the voxel that starts at `low`.
fn between(low: f64, from: f64, by: f64) struct { first: f64, last: f64 } {
    const lo = low - 0.5;
    const hi = low + 2.5;
    if (by == 0) {
        return if (lo <= from and from <= hi) .{ .first = 0, .last = 1 } else .{ .first = 1, .last = 0 };
    }
    const a = (lo - from) / by;
    const b = (hi - from) / by;
    return .{ .first = @min(a, b), .last = @max(a, b) };
}

const SplitMix64 = struct {
    state: u64,

    fn next(s: *SplitMix64) u64 {
        s.state +%= 0x9e3779b97f4a7c15;
        var z = s.state;
        z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
        z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
        return z ^ (z >> 31);
    }

    fn uniform(s: *SplitMix64) f64 {
        const bits: f64 = @floatFromInt(s.next() >> 11);
        return bits / 9007199254740992.0;
    }
};

// Move along one axis, bouncing off the walls at 0 and `limit`.
fn fly(position: *f64, velocity: *f64, limit: f64) void {
    position.* += velocity.*;
    if (position.* < 0) {
        position.* = -position.*;
        velocity.* = -velocity.*;
    } else if (position.* > limit) {
        position.* = limit - (position.* - limit);
        velocity.* = -velocity.*;
    }
}

fn voxelOf(position: f64) i64 {
    return @intFromFloat(@floor(position / 2));
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);
    const depth = @as(f64, @floatFromInt(n)) / 50;

    var random: SplitMix64 = .{ .state = 42 };
    const aircraft = try gpa.alloc(Aircraft, n);
    defer gpa.free(aircraft);
    for (aircraft) |*a| {
        a.position = .{ .x = random.uniform() * width, .y = random.uniform() * depth, .z = random.uniform() * height };
        a.velocity = .{ .x = random.uniform() * 2 - 1, .y = random.uniform() * 2 - 1, .z = random.uniform() * 0.2 - 0.1 };
    }
    const motions = try gpa.alloc(Motion, n);
    defer gpa.free(motions);

    var entries: usize = 0;
    var pairs: usize = 0;
    var collisions: usize = 0;
    for (0..frames) |_| {
        for (aircraft, motions) |*a, *m| {
            const from = a.position;
            fly(&a.position.x, &a.velocity.x, width);
            fly(&a.position.y, &a.velocity.y, depth);
            fly(&a.position.z, &a.velocity.z, height);
            m.* = .{ .from = from, .to = a.position };
        }

        var voxels: std.AutoHashMap(Voxel, std.ArrayList(usize)) = .init(gpa);
        defer voxels.deinit();
        for (motions, 0..) |m, i| {
            const x0 = voxelOf(@min(m.from.x, m.to.x) - 0.5);
            const x1 = voxelOf(@max(m.from.x, m.to.x) + 0.5);
            const y0 = voxelOf(@min(m.from.y, m.to.y) - 0.5);
            const y1 = voxelOf(@max(m.from.y, m.to.y) + 0.5);
            var x = x0;
            while (x <= x1) : (x += 1) {
                var y = y0;
                while (y <= y1) : (y += 1) {
                    const v: Voxel = .{ .x = x, .y = y };
                    if (!m.touches(v)) continue;
                    const group = try voxels.getOrPut(v);
                    if (!group.found_existing) group.value_ptr.* = .empty;
                    try group.value_ptr.append(gpa, i);
                }
            }
        }

        var groups = voxels.valueIterator();
        while (groups.next()) |group| {
            entries += group.items.len;
            for (group.items, 0..) |a, i| {
                for (group.items[i + 1 ..]) |b| {
                    pairs += 1;
                    if (motions[a].collides(motions[b])) collisions += 1;
                }
            }
            group.deinit(gpa);
        }
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {} {}\n", .{ entries, pairs, collisions });
    try stdout.interface.flush();
}
