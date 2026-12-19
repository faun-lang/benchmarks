// Regex NFA: match generated log lines against a regular expression by stepping a Thompson NFA's set of states over each byte.
const std = @import("std");

const Inst = union(enum) {
    range: struct { u8, u8 },
    split: struct { usize, usize },
    jump: usize,
    match,
};

fn char(c: u8) Inst {
    return .{ .range = .{ c, c } };
}

fn range(low: u8, high: u8) Inst {
    return .{ .range = .{ low, high } };
}

fn split(a: usize, b: usize) Inst {
    return .{ .split = .{ a, b } };
}

fn jump(a: usize) Inst {
    return .{ .jump = a };
}

// .*(err|warn)[0-9]+:[a-z]+(dx|vk)[0-9a-f]+
// zig fmt: off
const program = [_]Inst{
    split(1, 3), range(0, 255), jump(0),
    split(4, 8), char('e'), char('r'), char('r'), jump(12),
    char('w'), char('a'), char('r'), char('n'),
    range('0', '9'), split(12, 14),
    char(':'),
    range('a', 'z'), split(15, 17),
    split(18, 21), char('d'), char('x'), jump(23), char('v'), char('k'),
    split(24, 26), range('0', '9'), jump(27), range('a', 'f'), split(23, 28),
    .match,
};
// zig fmt: on

const entries = [_][]const u8{
    "err42:shddx3f",  "warn7:qvk0a",  "err:shddx3f", "note42:shddx3f",
    "warn13_shddx3f", "err5:shdgl3f", "warn99:vk",   "err1:abvkf",
};

const Set = struct {
    states: [program.len]usize = undefined,
    len: usize = 0,

    fn slice(set: *const Set) []const usize {
        return set.states[0..set.len];
    }
};

// Adds state `s` to the set, following splits and jumps.
fn add(set: *Set, s: usize) void {
    switch (program[s]) {
        .split => |next| {
            add(set, next[0]);
            add(set, next[1]);
        },
        .jump => |next| add(set, next),
        else => if (std.mem.indexOfScalar(usize, set.slice(), s) == null) {
            set.states[set.len] = s;
            set.len += 1;
        },
    }
}

fn matches(line: []const u8) bool {
    var current: Set = .{};
    add(&current, 0);
    for (line) |byte| {
        var next: Set = .{};
        for (current.slice()) |s| {
            switch (program[s]) {
                .match => return true,
                .range => |bounds| if (byte >= bounds[0] and byte <= bounds[1]) add(&next, s + 1),
                else => {},
            }
        }
        current = next;
    }
    for (current.slice()) |s| {
        if (program[s] == .match) return true;
    }
    return false;
}

fn nextRandom(state: *u64) u64 {
    state.* +%= 0x9e3779b97f4a7c15;
    var z = state.*;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const lines = try std.fmt.parseInt(u64, args.next() orelse "1000", 10);

    var state: u64 = 0;
    var matched: u64 = 0;
    var sum: u64 = 0;
    var line: [64]u8 = undefined;
    for (0..lines) |n| {
        const r = nextRandom(&state);
        for (&line, 0..) |*byte, i| byte.* = @intCast('a' + (r +% 7 * i) % 26);
        const entry = entries[r >> 8 & 7];
        const at = (r >> 16) % 32;
        @memcpy(line[at..][0..entry.len], entry);
        if (matches(&line)) {
            matched += 1;
            sum += n;
        }
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {}\n", .{ matched, sum });
    try stdout.interface.flush();
}
