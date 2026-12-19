// DeltaBlue: an incremental constraint solver, on a chain of equalities and on scaled pairs.
const std = @import("std");
const Allocator = std.mem.Allocator;

// Strengths, strongest first: a smaller number is stronger.
const required = -800;
const preferred = -400;
const strong_default = -200;
const normal = 0;
const weakest = 10000;

const List = std.ArrayList(*Constraint);

const Variable = struct {
    value: i64 = 0,
    constraints: List = .empty,
    determined_by: ?*Constraint = null,
    mark: u64 = 0,
    walk_strength: i32 = weakest,
    stay: bool = true,
};

const Direction = enum { none, forward, backward };

// Runs forward from `from` to `to`, backward, or not at all. An edit or a
// stay constraint has only `to`. A scale constraint keeps
// to = from * scale + offset.
const Constraint = struct {
    kind: enum { edit, stay, equality, scale },
    strength: i32,
    direction: Direction = .none,
    from: ?*Variable = null,
    to: *Variable,
    scale: ?*Variable = null,
    offset: ?*Variable = null,

    fn input(c: *const Constraint) *Variable {
        return if (c.direction == .forward) c.from.? else c.to;
    }

    fn output(c: *const Constraint) *Variable {
        return if (c.direction == .backward) c.from.? else c.to;
    }

    fn ends(c: *const Constraint) [4]?*Variable {
        return .{ c.from, c.to, c.scale, c.offset };
    }

    fn detach(c: *Constraint) void {
        for (c.ends()) |end| {
            const v = end orelse continue;
            const at = std.mem.indexOfScalar(*Constraint, v.constraints.items, c).?;
            _ = v.constraints.orderedRemove(at);
            if (v.determined_by == c) v.determined_by = null;
        }
        c.direction = .none;
    }

    // Towards the end that is not marked, or else the weaker end, if the
    // constraint is stronger than that end.
    fn choose(c: *const Constraint, mark: u64) Direction {
        const forward = if (c.from) |from|
            from.mark == mark or (c.to.mark != mark and from.walk_strength <= c.to.walk_strength)
        else
            true;
        const out = if (forward) c.to else c.from.?;
        if (out.mark == mark or c.strength >= out.walk_strength) return .none;
        return if (forward) .forward else .backward;
    }

    fn execute(c: *Constraint) void {
        const from = c.from orelse return;
        switch (c.kind) {
            .edit, .stay => {},
            .equality => if (c.direction == .forward) {
                c.to.value = from.value;
            } else {
                from.value = c.to.value;
            },
            .scale => if (c.direction == .forward) {
                c.to.value = from.value * c.scale.?.value + c.offset.?.value;
            } else {
                from.value = @divTrunc(c.to.value - c.offset.?.value, c.scale.?.value);
            },
        }
    }

    // Gives the output the strength and stay its inputs give it, and works it
    // out where it stays.
    fn recalculate(c: *Constraint) void {
        const out = c.output();
        if (c.kind == .edit or c.kind == .stay) {
            out.walk_strength = c.strength;
            out.stay = c.kind == .stay;
            return;
        }
        const in = c.input();
        out.walk_strength = @max(in.walk_strength, c.strength);
        out.stay = in.stay and (c.kind != .scale or (c.scale.?.stay and c.offset.?.stay));
        if (out.stay) c.execute();
    }

    fn markInputs(c: *Constraint, mark: u64) void {
        if (c.from != null) c.input().mark = mark;
        if (c.scale) |scale| scale.mark = mark;
        if (c.offset) |offset| offset.mark = mark;
    }
};

const Planner = struct {
    gpa: Allocator,
    marks: u64 = 1,
    made: List = .empty,

    fn newMark(p: *Planner) u64 {
        p.marks += 1;
        return p.marks;
    }

    // Pushes the satisfied constraints on `v`, but for the one that
    // determines it.
    fn pushConsumers(p: *Planner, todo: *List, v: *Variable) !void {
        for (v.constraints.items) |c| {
            if (c != v.determined_by and c.direction != .none) try todo.append(p.gpa, c);
        }
    }

    // Works out the strengths downstream of `c`, which was just satisfied.
    fn propagate(p: *Planner, c: *Constraint, mark: u64) !void {
        var todo: List = .empty;
        defer todo.deinit(p.gpa);
        try todo.append(p.gpa, c);
        while (todo.pop()) |d| {
            if (d.output().mark == mark) return error.Cycle;
            d.recalculate();
            try p.pushConsumers(&todo, d.output());
        }
    }

    // Satisfies `c` if it can, and returns the constraint it overrode.
    fn satisfy(p: *Planner, c: *Constraint, mark: u64) !?*Constraint {
        c.direction = c.choose(mark);
        if (c.direction == .none) {
            if (c.strength == required) return error.Unsatisfied;
            return null;
        }
        c.markInputs(mark);
        const out = c.output();
        const overridden = out.determined_by;
        if (overridden) |o| o.direction = .none;
        out.determined_by = c;
        try p.propagate(c, mark);
        out.mark = mark;
        return overridden;
    }

    fn add(p: *Planner, c: *Constraint) !void {
        const mark = p.newMark();
        var overridden = try p.satisfy(c, mark);
        while (overridden) |o| overridden = try p.satisfy(o, mark);
    }

    // Takes `c` away, works out the strengths downstream of its output
    // again, and adds back what that left unsatisfied, strongest first.
    fn remove(p: *Planner, c: *Constraint) !void {
        var v = c.output();
        c.detach();
        v.determined_by = null;
        v.walk_strength = weakest;
        v.stay = true;
        var todo: List = .empty;
        defer todo.deinit(p.gpa);
        var unsatisfied: List = .empty;
        defer unsatisfied.deinit(p.gpa);
        while (true) {
            for (v.constraints.items) |d| {
                if (d.direction == .none) {
                    try unsatisfied.append(p.gpa, d);
                } else if (d != v.determined_by) {
                    d.recalculate();
                    try todo.append(p.gpa, d);
                }
            }
            v = (todo.pop() orelse break).output();
        }
        std.mem.sort(*Constraint, unsatisfied.items, {}, stronger);
        for (unsatisfied.items) |d| try p.add(d);
    }

    fn stronger(_: void, a: *Constraint, b: *Constraint) bool {
        return a.strength < b.strength;
    }

    fn constrain(p: *Planner, constraint: Constraint) !*Constraint {
        const c = try p.gpa.create(Constraint);
        c.* = constraint;
        try p.made.append(p.gpa, c);
        for (c.ends()) |end| {
            if (end) |v| try v.constraints.append(p.gpa, c);
        }
        try p.add(c);
        return c;
    }

    fn destroy(p: *Planner, c: *Constraint) !void {
        if (c.direction != .none) try p.remove(c) else c.detach();
    }

    // The constraints to run, in order, when the variable `edit` holds
    // changes.
    fn makePlan(p: *Planner, edit: *Constraint) !List {
        const mark = p.newMark();
        var plan: List = .empty;
        var todo: List = .empty;
        defer todo.deinit(p.gpa);
        try todo.append(p.gpa, edit);
        while (todo.pop()) |c| {
            const out = c.output();
            const known = c.from == null or blk: {
                const in = c.input();
                break :blk in.mark == mark or in.stay or in.determined_by == null;
            };
            if (out.mark != mark and known) {
                try plan.append(p.gpa, c);
                out.mark = mark;
                try p.pushConsumers(&todo, out);
            }
        }
        return plan;
    }

    // Sets `v` to `value` ten times through an edit constraint, and lets it
    // go.
    fn change(p: *Planner, v: *Variable, value: i64) !void {
        const edit = try p.constrain(.{ .kind = .edit, .strength = preferred, .to = v });
        var plan = try p.makePlan(edit);
        defer plan.deinit(p.gpa);
        for (0..10) |_| {
            v.value = value;
            run(plan);
        }
        try p.destroy(edit);
    }

    fn variables(p: *Planner, count: usize) ![]Variable {
        const v = try p.gpa.alloc(Variable, count);
        @memset(v, .{});
        return v;
    }

    fn deinit(p: *Planner, v: []Variable) void {
        for (v) |*variable| variable.constraints.deinit(p.gpa);
        p.gpa.free(v);
        for (p.made.items) |c| p.gpa.destroy(c);
        p.made.deinit(p.gpa);
    }
};

fn run(plan: List) void {
    for (plan.items) |c| c.execute();
}

// A chain of `n` equalities held at its end, its start edited 100 times.
fn chain(gpa: Allocator, out: *std.Io.Writer, n: usize) !void {
    var p: Planner = .{ .gpa = gpa };
    const v = try p.variables(n + 1);
    defer p.deinit(v);
    for (0..n) |i| {
        _ = try p.constrain(.{ .kind = .equality, .strength = required, .from = &v[i], .to = &v[i + 1] });
    }
    _ = try p.constrain(.{ .kind = .stay, .strength = strong_default, .to = &v[n] });
    const edit = try p.constrain(.{ .kind = .edit, .strength = preferred, .to = &v[0] });
    var plan = try p.makePlan(edit);
    defer plan.deinit(gpa);
    for (0..100) |i| {
        v[0].value = @intCast(i);
        run(plan);
    }
    try p.destroy(edit);
    try out.print("chain: {d} marks, end value {d}\n", .{ p.marks, v[n].value });
}

fn sumEnds(v: []const Variable) i64 {
    var sum: i64 = 0;
    var i: usize = 3;
    while (i < v.len) : (i += 2) sum += v[i].value;
    return sum;
}

// `n` pairs, each the other scaled by a shared scale and offset, which
// change. Variable 0 is the scale, 1 the offset, and pair i is 2 + 2i and
// 3 + 2i.
fn projection(gpa: Allocator, out: *std.Io.Writer, n: usize) !void {
    var p: Planner = .{ .gpa = gpa };
    const v = try p.variables(2 + 2 * n);
    defer p.deinit(v);
    const scale = &v[0];
    const offset = &v[1];
    scale.value = 10;
    offset.value = 1000;
    for (0..n) |i| {
        const from = &v[2 + 2 * i];
        const to = &v[3 + 2 * i];
        from.value = @intCast(i + 1);
        to.value = @intCast(i + 1);
        _ = try p.constrain(.{ .kind = .stay, .strength = normal, .to = from });
        _ = try p.constrain(.{ .kind = .scale, .strength = required, .from = from, .to = to, .scale = scale, .offset = offset });
    }
    const from = &v[2 * n];
    const to = &v[2 * n + 1];
    try p.change(from, 17);
    const first = to.value;
    try p.change(to, 1050);
    const second = from.value;
    try p.change(scale, 5);
    const third = sumEnds(v);
    try p.change(offset, 2000);
    try out.print("projection: {d} marks, values {d} {d} {d} {d}\n", .{ p.marks, first, second, third, sumEnds(v) });
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "100", 10);

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try chain(init.gpa, &stdout.interface, n);
    try projection(init.gpa, &stdout.interface, n);
    try stdout.interface.flush();
}
