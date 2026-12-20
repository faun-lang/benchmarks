// SAT: decide random 3-SAT instances by DPLL with two watched literals.
const std = @import("std");

// 4.26 clauses a variable, where random 3-SAT is hardest.
const variables = 60;
const clause_count = 256;

fn nextRandom(state: *u64) u64 {
    state.* +%= 0x9e3779b97f4a7c15;
    var z = state.*;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

// A literal is twice its variable, plus one if negated. A clause watches its first two.
const Solver = struct {
    gpa: std.mem.Allocator,
    clauses: [clause_count][3]usize,
    watches: [2 * variables]std.ArrayList(usize) = @splat(.empty),
    value: [variables]i8 = @splat(0), // 1 true, -1 false, 0 not yet
    trail: std.ArrayList(usize) = .empty,
    propagated: usize = 0,
    decisions: usize = 0,

    fn init(gpa: std.mem.Allocator, clauses: [clause_count][3]usize) !Solver {
        var s: Solver = .{ .gpa = gpa, .clauses = clauses };
        for (clauses, 0..) |literals, c| {
            try s.watches[literals[0]].append(gpa, c);
            try s.watches[literals[1]].append(gpa, c);
        }
        try s.trail.ensureTotalCapacity(gpa, variables);
        return s;
    }

    fn deinit(s: *Solver) void {
        for (&s.watches) |*watching| watching.deinit(s.gpa);
        s.trail.deinit(s.gpa);
    }

    fn truth(s: *const Solver, literal: usize) i8 {
        const value = s.value[literal >> 1];
        return if (literal & 1 == 1) -value else value;
    }

    fn assign(s: *Solver, literal: usize) void {
        s.value[literal >> 1] = if (literal & 1 == 1) -1 else 1;
        s.trail.appendAssumeCapacity(literal);
    }

    // Whether the trail's literals imply others without making a clause false.
    fn propagate(s: *Solver) !bool {
        while (s.propagated < s.trail.items.len) {
            const falsified = s.trail.items[s.propagated] ^ 1;
            s.propagated += 1;
            const watching = &s.watches[falsified];
            var kept: usize = 0;
            var i: usize = 0;
            while (i < watching.items.len) : (i += 1) {
                const c = watching.items[i];
                const literals = &s.clauses[c];
                if (literals[0] == falsified) std.mem.swap(usize, &literals[0], &literals[1]);
                if (s.truth(literals[0]) > 0) {
                    watching.items[kept] = c;
                    kept += 1;
                } else if (s.truth(literals[2]) >= 0) {
                    std.mem.swap(usize, &literals[1], &literals[2]);
                    try s.watches[literals[1]].append(s.gpa, c);
                } else if (s.truth(literals[0]) == 0) {
                    watching.items[kept] = c;
                    kept += 1;
                    s.assign(literals[0]);
                } else {
                    while (i < watching.items.len) : (i += 1) {
                        watching.items[kept] = watching.items[i];
                        kept += 1;
                    }
                    watching.shrinkRetainingCapacity(kept);
                    return false;
                }
            }
            watching.shrinkRetainingCapacity(kept);
        }
        return true;
    }

    fn solve(s: *Solver) !bool {
        if (!try s.propagate()) return false;
        const v = std.mem.indexOfScalar(i8, &s.value, 0) orelse return true;
        s.decisions += 1;
        const mark = s.trail.items.len;
        for (0..2) |negated| {
            s.assign(2 * v + negated);
            if (try s.solve()) return true;
            for (s.trail.items[mark..]) |literal| s.value[literal >> 1] = 0;
            s.trail.shrinkRetainingCapacity(mark);
            s.propagated = mark;
        }
        return false;
    }
};

fn repeats(literals: []const usize, variable: u64) bool {
    for (literals) |literal| {
        if (literal >> 1 == variable) return true;
    }
    return false;
}

fn generate(state: *u64) [clause_count][3]usize {
    var clauses: [clause_count][3]usize = undefined;
    for (&clauses) |*literals| {
        for (0..3) |k| {
            var r = nextRandom(state);
            while (repeats(literals[0..k], r % variables)) r = nextRandom(state);
            literals[k] = @intCast(r % variables * 2 + (r >> 63));
        }
    }
    return clauses;
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const instances = try std.fmt.parseInt(usize, args.next() orelse "1", 10);

    var state: u64 = 0;
    var satisfiable: usize = 0;
    var decisions: usize = 0;
    for (0..instances) |_| {
        var solver = try Solver.init(init.gpa, generate(&state));
        defer solver.deinit();
        if (try solver.solve()) satisfiable += 1;
        decisions += solver.decisions;
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {} {}\n", .{ satisfiable, instances - satisfiable, decisions });
    try stdout.interface.flush();
}
