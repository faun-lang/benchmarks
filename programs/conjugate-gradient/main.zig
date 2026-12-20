// Conjugate gradient: solve a sparse symmetric system stored in compressed rows.
const std = @import("std");
const Allocator = std.mem.Allocator;

const rounds = 20;

const SplitMix64 = struct {
    state: u64,

    fn next(s: *SplitMix64) u64 {
        s.state +%= 0x9e3779b97f4a7c15;
        var z = s.state;
        z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
        z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
        return z ^ (z >> 31);
    }

    fn below(s: *SplitMix64, n: usize) usize {
        return @intCast(s.next() % n);
    }

    fn fraction(s: *SplitMix64) f64 {
        return @as(f64, @floatFromInt(s.next() >> 11)) * 0x1p-53;
    }
};

const Edge = struct { from: usize, to: usize, weight: f64 };

// Row i's entries are columns[starts[i]..starts[i + 1]], its diagonal first.
const Matrix = struct {
    starts: []usize,
    columns: []usize,
    values: []f64,

    fn random(gpa: Allocator, n: usize, generator: *SplitMix64) !Matrix {
        var edges: std.ArrayList(Edge) = .empty;
        defer edges.deinit(gpa);
        for (0..4 * n) |_| {
            const i = generator.below(n);
            const j = generator.below(n);
            const w = generator.fraction();
            if (i != j) try edges.append(gpa, .{ .from = i, .to = j, .weight = w });
        }

        const starts = try gpa.alloc(usize, n + 1);
        starts[0] = 0;
        @memset(starts[1..], 1);
        for (edges.items) |e| {
            starts[e.from + 1] += 1;
            starts[e.to + 1] += 1;
        }
        for (0..n) |i| starts[i + 1] += starts[i];
        const columns = try gpa.alloc(usize, starts[n]);
        const values = try gpa.alloc(f64, starts[n]);
        const filled = try gpa.alloc(usize, n);
        defer gpa.free(filled);
        for (filled, starts[0..n]) |*f, start| f.* = start + 1;
        for (edges.items) |e| {
            columns[filled[e.from]] = e.to;
            values[filled[e.from]] = -e.weight;
            filled[e.from] += 1;
            columns[filled[e.to]] = e.from;
            values[filled[e.to]] = -e.weight;
            filled[e.to] += 1;
        }
        for (0..n) |i| {
            var sum: f64 = 0;
            for (values[starts[i] + 1 .. starts[i + 1]]) |value| sum -= value;
            columns[starts[i]] = i;
            values[starts[i]] = 1 + sum;
        }
        return .{ .starts = starts, .columns = columns, .values = values };
    }

    fn deinit(a: Matrix, gpa: Allocator) void {
        gpa.free(a.starts);
        gpa.free(a.columns);
        gpa.free(a.values);
    }

    fn multiply(a: Matrix, p: []const f64, q: []f64) void {
        for (q, 0..) |*out, i| {
            var sum: f64 = 0;
            for (a.starts[i]..a.starts[i + 1]) |k| sum += a.values[k] * p[a.columns[k]];
            out.* = sum;
        }
    }
};

fn dot(u: []const f64, v: []const f64) f64 {
    var sum: f64 = 0;
    for (u, v) |a, b| sum += a * b;
    return sum;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    var generator: SplitMix64 = .{ .state = 0 };
    const a = try Matrix.random(gpa, n, &generator);
    defer a.deinit(gpa);
    const x = try gpa.alloc(f64, n);
    defer gpa.free(x);
    const r = try gpa.alloc(f64, n);
    defer gpa.free(r);
    const p = try gpa.alloc(f64, n);
    defer gpa.free(p);
    const q = try gpa.alloc(f64, n);
    defer gpa.free(q);
    @memset(x, 0);
    for (r, p) |*ri, *pi| {
        ri.* = generator.fraction();
        pi.* = ri.*;
    }

    var rr = dot(r, r);
    for (0..rounds) |_| {
        a.multiply(p, q);
        const alpha = rr / dot(p, q);
        for (x, r, p, q) |*xi, *ri, pi, qi| {
            xi.* += alpha * pi;
            ri.* -= alpha * qi;
        }
        const next = dot(r, r);
        const beta = next / rr;
        for (p, r) |*pi, ri| pi.* = ri + beta * pi.*;
        rr = next;
    }

    var sum: f64 = 0;
    for (x) |value| sum += value;

    var buffer: [128]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("residual {d:.9}\nsum {d:.9}\n", .{ @sqrt(rr), sum });
    try stdout.interface.flush();
}
