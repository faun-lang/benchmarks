// DeltaBlue: an incremental constraint solver, on a chain of N variables and on
// N scaled pairs of variables.
// This repo's Zig, after Are We Fast Yet's benchmarks/C++/src/deltablue.h and
// deltablue.cpp (Mario Wolczko's terms, see AWFY's LICENSE.md), changed to take
// its size as an argument and to print the marks each test used. A strength is
// its number, without the dictionaries that look it up by name, a
// constraint's kind is a tagged union its functions switch on, and the walks
// that took a closure are loops.

const std = @import("std");
const Allocator = std.mem.Allocator;

// AWFY's Vector: an array that grows at its end and is taken from its front.
fn Vector(comptime T: type) type {
    return struct {
        const Self = @This();

        storage: []T = &.{},
        first: usize = 0,
        last: usize = 0,

        fn init(gpa: Allocator, capacity: usize) Allocator.Error!Self {
            return .{ .storage = try gpa.alloc(T, capacity) };
        }

        fn with(gpa: Allocator, elem: T) Allocator.Error!Self {
            var v = try init(gpa, 1);
            try v.append(gpa, elem);
            return v;
        }

        fn deinit(v: *Self, gpa: Allocator) void {
            gpa.free(v.storage);
        }

        fn append(v: *Self, gpa: Allocator, elem: T) Allocator.Error!void {
            if (v.storage.len == 0) {
                v.storage = try gpa.alloc(T, 10);
            } else if (v.last >= v.storage.len) {
                v.storage = try gpa.realloc(v.storage, v.storage.len * 2);
            }
            v.storage[v.last] = elem;
            v.last += 1;
        }

        fn isEmpty(v: *const Self) bool {
            return v.last == v.first;
        }

        fn items(v: *const Self) []T {
            return v.storage[v.first..v.last];
        }

        fn removeFirst(v: *Self) ?T {
            if (v.isEmpty()) return null;
            v.first += 1;
            return v.storage[v.first - 1];
        }

        fn remove(v: *Self, obj: T) void {
            var new_last = v.first;
            for (v.storage[v.first..v.last]) |elem| {
                if (elem != obj) {
                    v.storage[new_last] = elem;
                    new_last += 1;
                }
            }
            v.last = new_last;
        }

        fn swap(v: *Self, i: usize, j: usize) void {
            std.mem.swap(T, &v.storage[i], &v.storage[j]);
        }

        // AWFY's own sort, a quicksort on the median of three.
        fn sortRange(v: *Self, i: usize, j: usize, comptime c: fn (T, T) i32) void {
            const n = j + 1 - i;
            if (n <= 1) return;
            var di = v.storage[i];
            var dj = v.storage[j];
            if (c(di, dj) > 0) {
                v.swap(i, j);
                std.mem.swap(T, &di, &dj);
            }
            if (n > 2) {
                const ij = (i + j) / 2;
                var dij = v.storage[ij];
                if (c(di, dij) <= 0) {
                    if (c(dij, dj) > 0) {
                        v.swap(j, ij);
                        dij = dj;
                    }
                } else {
                    v.swap(i, ij);
                    dij = di;
                }
                if (n > 3) {
                    var k = i;
                    var l = j - 1;
                    while (true) {
                        while (k <= l and c(dij, v.storage[l]) <= 0) l -= 1;
                        k += 1;
                        while (k <= l and c(v.storage[k], dij) <= 0) k += 1;
                        if (k > l) break;
                        v.swap(k, l);
                    }
                    v.sortRange(i, l, c);
                    v.sortRange(k, j, c);
                }
            }
        }

        fn sort(v: *Self, comptime c: fn (T, T) i32) void {
            if (!v.isEmpty()) v.sortRange(v.first, v.last - 1, c);
        }
    };
}

// Strengths, strongest first: a smaller number is stronger.
const absolute_strongest: i32 = -10000;
const required: i32 = -800;
const strong_preferred: i32 = -600;
const preferred: i32 = -400;
const strong_default: i32 = -200;
const default: i32 = 0;
const weak_default: i32 = 500;
const absolute_weakest: i32 = 10000;

fn stronger(s: i32, t: i32) bool {
    return s < t;
}

fn weaker(s: i32, t: i32) bool {
    return s > t;
}

fn weakest(s: i32, t: i32) i32 {
    return if (weaker(t, s)) t else s;
}

const Direction = enum { forward, backward, none };

const Variable = struct {
    value: i32,
    constraints: Vector(*Constraint),
    determined_by: ?*Constraint = null,
    mark: i32 = 0,
    walk_strength: i32 = absolute_weakest,
    stay: bool = true,

    fn removeConstraint(v: *Variable, c: *Constraint) void {
        v.constraints.remove(c);
        if (v.determined_by == c) v.determined_by = null;
    }
};

// An edit or stay constraint's variable, and whether it is satisfied.
const Unary = struct {
    output: *Variable,
    satisfied: bool = false,
};

// An equality or scale constraint's two ends, and which way it runs.
const Binary = struct {
    v1: *Variable,
    v2: *Variable,
    direction: Direction = .none,

    fn input(b: *const Binary) *Variable {
        return if (b.direction == .forward) b.v1 else b.v2;
    }

    fn output(b: *const Binary) *Variable {
        return if (b.direction == .forward) b.v2 else b.v1;
    }
};

// A scale constraint's ends and its other inputs.
const Scale = struct {
    ends: Binary,
    scale: *Variable,
    offset: *Variable,
};

const Constraint = struct {
    strength: i32,
    kind: union(enum) {
        edit: Unary,
        stay: Unary,
        equality: Binary,
        scale: Scale,
    },

    fn isInput(c: *const Constraint) bool {
        return c.kind == .edit;
    }

    fn isSatisfied(c: *const Constraint) bool {
        return switch (c.kind) {
            .edit, .stay => |u| u.satisfied,
            .equality => |b| b.direction != .none,
            .scale => |s| s.ends.direction != .none,
        };
    }

    fn addToGraph(c: *Constraint, gpa: Allocator) Allocator.Error!void {
        switch (c.kind) {
            .edit, .stay => |*u| {
                try u.output.constraints.append(gpa, c);
                u.satisfied = false;
            },
            .equality => |*b| {
                try b.v1.constraints.append(gpa, c);
                try b.v2.constraints.append(gpa, c);
                b.direction = .none;
            },
            .scale => |*s| {
                try s.ends.v1.constraints.append(gpa, c);
                try s.ends.v2.constraints.append(gpa, c);
                try s.scale.constraints.append(gpa, c);
                try s.offset.constraints.append(gpa, c);
                s.ends.direction = .none;
            },
        }
    }

    fn removeFromGraph(c: *Constraint) void {
        switch (c.kind) {
            .edit, .stay => |*u| {
                u.output.removeConstraint(c);
                u.satisfied = false;
            },
            .equality => |*b| {
                b.v1.removeConstraint(c);
                b.v2.removeConstraint(c);
                b.direction = .none;
            },
            .scale => |*s| {
                s.ends.v1.removeConstraint(c);
                s.ends.v2.removeConstraint(c);
                s.scale.removeConstraint(c);
                s.offset.removeConstraint(c);
                s.ends.direction = .none;
            },
        }
    }

    // The two ends of an equality or scale constraint.
    fn ends(c: *Constraint) ?*Binary {
        return switch (c.kind) {
            .edit, .stay => null,
            .equality => |*b| b,
            .scale => |*s| &s.ends,
        };
    }

    fn chooseMethod(c: *Constraint, mark: i32) void {
        switch (c.kind) {
            .edit, .stay => |*u| {
                u.satisfied = u.output.mark != mark and stronger(c.strength, u.output.walk_strength);
                return;
            },
            .equality, .scale => {},
        }
        const b = c.ends().?;
        const v1 = b.v1;
        const v2 = b.v2;
        if (v1.mark == mark) {
            b.direction = if (v2.mark != mark and stronger(c.strength, v2.walk_strength)) .forward else .none;
        } else if (v2.mark == mark) {
            b.direction = if (v1.mark != mark and stronger(c.strength, v1.walk_strength)) .backward else .none;
        } else if (weaker(v1.walk_strength, v2.walk_strength)) {
            b.direction = if (stronger(c.strength, v1.walk_strength)) .backward else .none;
        } else {
            b.direction = if (stronger(c.strength, v2.walk_strength)) .forward else .none;
        }
    }

    fn execute(c: *const Constraint) void {
        switch (c.kind) {
            .edit, .stay => {},
            .equality => |b| {
                if (b.direction == .forward) {
                    b.v2.value = b.v1.value;
                } else {
                    b.v1.value = b.v2.value;
                }
            },
            .scale => |s| {
                if (s.ends.direction == .forward) {
                    s.ends.v2.value = s.ends.v1.value * s.scale.value + s.offset.value;
                } else {
                    s.ends.v1.value = @divTrunc(s.ends.v2.value - s.offset.value, s.scale.value);
                }
            },
        }
    }

    fn markInputs(c: *const Constraint, mark: i32) void {
        switch (c.kind) {
            .edit, .stay => {},
            .equality => |b| b.input().mark = mark,
            .scale => |s| {
                s.ends.input().mark = mark;
                s.scale.mark = mark;
                s.offset.mark = mark;
            },
        }
    }

    // Whether every input is known: AWFY's scale constraint asks only of its end,
    // as a binary constraint does, not of its scale and offset.
    fn inputsKnown(c: *Constraint, mark: i32) bool {
        const b = c.ends() orelse return true;
        const v = b.input();
        return v.mark == mark or v.stay or v.determined_by == null;
    }

    fn markUnsatisfied(c: *Constraint) void {
        switch (c.kind) {
            .edit, .stay => |*u| u.satisfied = false,
            .equality => |*b| b.direction = .none,
            .scale => |*s| s.ends.direction = .none,
        }
    }

    fn getOutput(c: *const Constraint) *Variable {
        return switch (c.kind) {
            .edit, .stay => |u| u.output,
            .equality => |b| b.output(),
            .scale => |s| s.ends.output(),
        };
    }

    fn recalculate(c: *Constraint) void {
        switch (c.kind) {
            .edit, .stay => |u| {
                u.output.walk_strength = c.strength;
                u.output.stay = !c.isInput();
                if (u.output.stay) c.execute();
            },
            .equality, .scale => {
                const b = c.ends().?;
                const in = b.input();
                const out = b.output();
                out.walk_strength = weakest(c.strength, in.walk_strength);
                out.stay = in.stay;
                if (c.kind == .scale) out.stay = out.stay and c.kind.scale.scale.stay and c.kind.scale.offset.stay;
                if (out.stay) c.execute();
            },
        }
    }
};

fn compareStrength(a: *Constraint, b: *Constraint) i32 {
    return if (stronger(a.strength, b.strength)) -1 else 1;
}

fn fail(message: []const u8) noreturn {
    std.debug.print("{s}\n", .{message});
    std.process.exit(1);
}

const Planner = struct {
    gpa: Allocator,
    current_mark: i32 = 1,
    tracked: Vector(*Constraint) = .{}, // every constraint made, freed at the end
    variables: Vector(*Variable) = .{},

    fn variable(p: *Planner, value: i32) Allocator.Error!*Variable {
        const v = try p.gpa.create(Variable);
        v.* = .{ .value = value, .constraints = try .init(p.gpa, 2) };
        try p.variables.append(p.gpa, v);
        return v;
    }

    fn newMark(p: *Planner) i32 {
        p.current_mark += 1;
        return p.current_mark;
    }

    fn addConstraintsConsumingTo(p: *Planner, v: *Variable, coll: *Vector(*Constraint)) Allocator.Error!void {
        const determining = v.determined_by;
        for (v.constraints.items()) |c| {
            if (c != determining and c.isSatisfied()) try coll.append(p.gpa, c);
        }
    }

    fn removePropagateFrom(p: *Planner, out: *Variable) Allocator.Error!Vector(*Constraint) {
        var unsatisfied: Vector(*Constraint) = try .init(p.gpa, 0);
        out.determined_by = null;
        out.walk_strength = absolute_weakest;
        out.stay = true;
        var todo: Vector(*Variable) = try .with(p.gpa, out);
        defer todo.deinit(p.gpa);
        while (todo.removeFirst()) |v| {
            for (v.constraints.items()) |c| {
                if (!c.isSatisfied()) try unsatisfied.append(p.gpa, c);
            }
            const determining = v.determined_by;
            for (v.constraints.items()) |c| {
                if (c != determining and c.isSatisfied()) {
                    c.recalculate();
                    try todo.append(p.gpa, c.getOutput());
                }
            }
        }
        unsatisfied.sort(compareStrength);
        return unsatisfied;
    }

    fn incrementalRemove(p: *Planner, c: *Constraint) Allocator.Error!void {
        const out = c.getOutput();
        c.markUnsatisfied();
        c.removeFromGraph();
        var unsatisfied = try p.removePropagateFrom(out);
        defer unsatisfied.deinit(p.gpa);
        for (unsatisfied.items()) |u| try p.incrementalAdd(u);
    }

    fn addPropagate(p: *Planner, c: *Constraint, mark: i32) Allocator.Error!bool {
        var todo: Vector(*Constraint) = try .with(p.gpa, c);
        defer todo.deinit(p.gpa);
        while (todo.removeFirst()) |d| {
            if (d.getOutput().mark == mark) {
                try p.incrementalRemove(c);
                return false;
            }
            d.recalculate();
            try p.addConstraintsConsumingTo(d.getOutput(), &todo);
        }
        return true;
    }

    fn satisfy(p: *Planner, c: *Constraint, mark: i32) Allocator.Error!?*Constraint {
        var overridden: ?*Constraint = null;
        c.chooseMethod(mark);
        if (c.isSatisfied()) {
            c.markInputs(mark);
            const out = c.getOutput();
            overridden = out.determined_by;
            if (overridden) |o| o.markUnsatisfied();
            out.determined_by = c;
            if (!try p.addPropagate(c, mark)) fail("Cycle encountered");
            out.mark = mark;
        } else if (c.strength == required) {
            fail("Could not satisfy a required constraint");
        }
        return overridden;
    }

    fn incrementalAdd(p: *Planner, c: *Constraint) Allocator.Error!void {
        const mark = p.newMark();
        var overridden = try p.satisfy(c, mark);
        while (overridden) |o| overridden = try p.satisfy(o, mark);
    }

    fn constraint(p: *Planner, c: Constraint) Allocator.Error!*Constraint {
        const made = try p.gpa.create(Constraint);
        made.* = c;
        try p.tracked.append(p.gpa, made);
        try made.addToGraph(p.gpa);
        try p.incrementalAdd(made);
        return made;
    }

    fn edit(p: *Planner, v: *Variable, strength: i32) Allocator.Error!*Constraint {
        return p.constraint(.{ .strength = strength, .kind = .{ .edit = .{ .output = v } } });
    }

    fn stay(p: *Planner, v: *Variable, strength: i32) Allocator.Error!*Constraint {
        return p.constraint(.{ .strength = strength, .kind = .{ .stay = .{ .output = v } } });
    }

    fn equality(p: *Planner, v1: *Variable, v2: *Variable, strength: i32) Allocator.Error!*Constraint {
        return p.constraint(.{ .strength = strength, .kind = .{ .equality = .{ .v1 = v1, .v2 = v2 } } });
    }

    fn scale(p: *Planner, src: *Variable, scale_var: *Variable, offset: *Variable, dest: *Variable, strength: i32) Allocator.Error!*Constraint {
        return p.constraint(.{ .strength = strength, .kind = .{ .scale = .{
            .ends = .{ .v1 = src, .v2 = dest },
            .scale = scale_var,
            .offset = offset,
        } } });
    }

    fn destroyConstraint(p: *Planner, c: *Constraint) Allocator.Error!void {
        if (c.isSatisfied()) try p.incrementalRemove(c);
        c.removeFromGraph();
    }

    fn makePlan(p: *Planner, sources: *Vector(*Constraint)) Allocator.Error!Vector(*Constraint) {
        const mark = p.newMark();
        var plan: Vector(*Constraint) = try .init(p.gpa, 15);
        const todo = sources;
        while (todo.removeFirst()) |c| {
            if (c.getOutput().mark != mark and c.inputsKnown(mark)) {
                try plan.append(p.gpa, c);
                c.getOutput().mark = mark;
                try p.addConstraintsConsumingTo(c.getOutput(), todo);
            }
        }
        return plan;
    }

    fn extractPlanFromConstraints(p: *Planner, constraints: *const Vector(*Constraint)) Allocator.Error!Vector(*Constraint) {
        var sources: Vector(*Constraint) = try .init(p.gpa, 0);
        defer sources.deinit(p.gpa);
        for (constraints.items()) |c| {
            if (c.isInput() and c.isSatisfied()) try sources.append(p.gpa, c);
        }
        return p.makePlan(&sources);
    }

    fn change(p: *Planner, v: *Variable, new_value: i32) Allocator.Error!void {
        const edit_constraint = try p.edit(v, preferred);
        var edits: Vector(*Constraint) = try .with(p.gpa, edit_constraint);
        defer edits.deinit(p.gpa);
        var plan = try p.extractPlanFromConstraints(&edits);
        defer plan.deinit(p.gpa);
        for (0..10) |_| {
            v.value = new_value;
            executePlan(&plan);
        }
        try p.destroyConstraint(edit_constraint);
    }

    fn releaseAll(p: *Planner) void {
        for (p.tracked.items()) |c| p.gpa.destroy(c);
        for (p.variables.items()) |v| {
            v.constraints.deinit(p.gpa);
            p.gpa.destroy(v);
        }
        p.tracked.deinit(p.gpa);
        p.variables.deinit(p.gpa);
    }
};

fn executePlan(plan: *const Vector(*Constraint)) void {
    for (plan.items()) |c| c.execute();
}

// Returns the marks the planner used.
fn chainTest(gpa: Allocator, n: i32) Allocator.Error!i32 {
    var planner: Planner = .{ .gpa = gpa };
    const count: usize = @intCast(n);
    const vars = try gpa.alloc(*Variable, count + 1);
    defer gpa.free(vars);
    for (vars) |*v| v.* = try planner.variable(0);
    for (0..count) |i| _ = try planner.equality(vars[i], vars[i + 1], required);
    _ = try planner.stay(vars[count], strong_default);

    const edit = try planner.edit(vars[0], preferred);
    var edits: Vector(*Constraint) = try .with(gpa, edit);
    var plan = try planner.extractPlanFromConstraints(&edits);
    defer plan.deinit(gpa);
    edits.deinit(gpa);

    var i: i32 = 0;
    while (i < 100) : (i += 1) {
        vars[0].value = i;
        executePlan(&plan);
        if (vars[count].value != i) fail("Chain test failed!");
    }
    try planner.destroyConstraint(edit);
    planner.releaseAll();
    return planner.current_mark;
}

fn projectionTest(gpa: Allocator, n: i32) Allocator.Error!i32 {
    var planner: Planner = .{ .gpa = gpa };
    var dests: Vector(*Variable) = try .init(gpa, 0);
    defer dests.deinit(gpa);
    const scale_var = try planner.variable(10);
    const offset = try planner.variable(1000);
    var src: *Variable = undefined;
    var dst: *Variable = undefined;
    var i: i32 = 1;
    while (i <= n) : (i += 1) {
        src = try planner.variable(i);
        dst = try planner.variable(i);
        try dests.append(gpa, dst);
        _ = try planner.stay(src, default);
        _ = try planner.scale(src, scale_var, offset, dst, required);
    }

    try planner.change(src, 17);
    if (dst.value != 1170) fail("Projection test 1 failed!");

    try planner.change(dst, 1050);
    if (src.value != 5) fail("Projection test 2 failed!");

    try planner.change(scale_var, 5);
    for (dests.items()[0 .. dests.items().len - 1], 1..) |d, k| {
        if (d.value != @as(i32, @intCast(k)) * 5 + 1000) fail("Projection test 3 failed!");
    }

    try planner.change(offset, 2000);
    for (dests.items()[0 .. dests.items().len - 1], 1..) |d, k| {
        if (d.value != @as(i32, @intCast(k)) * 5 + 2000) fail("Projection test 4 failed!");
    }
    planner.releaseAll();
    return planner.current_mark;
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(i32, args.next() orelse return error.Usage, 10);
    const chain = try chainTest(init.gpa, n);
    const projection = try projectionTest(init.gpa, n);
    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("verified\n", .{});
    try out.print("chain test marks: {d}\n", .{chain});
    try out.print("projection test marks: {d}\n", .{projection});
    try out.flush();
}
