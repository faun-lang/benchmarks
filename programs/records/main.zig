// Records: log events of four kinds, and add the log up ten times.
const std = @import("std");

const Event = union(enum) {
    tick,
    move: struct { id: i32, dx: i16, dy: i16 },
    say: struct { id: i32, word: []u8 },
    quit: struct { id: i32, code: u8 },

    fn weight(e: Event, pass: i64) i64 {
        return switch (e) {
            .tick => 1,
            .move => |m| m.id + pass * m.dx + m.dy,
            .say => |s| s.id + pass * @as(i64, @intCast(s.word.len)) + s.word[0],
            .quit => |q| q.id + pass * q.code,
        };
    }
};

// SplitMix64.
const Random = struct {
    state: u64 = 0,

    fn next(r: *Random) u64 {
        r.state +%= 0x9e3779b97f4a7c15;
        var z = r.state;
        z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
        z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
        return z ^ (z >> 31);
    }

    fn below(r: *Random, n: u64) u64 {
        return r.next() % n;
    }

    fn event(r: *Random, gpa: std.mem.Allocator) !Event {
        switch (r.below(8)) {
            0...3 => {
                const id: i32 = @intCast(r.below(100000));
                const dx = @as(i16, @intCast(r.below(201))) - 100;
                const dy = @as(i16, @intCast(r.below(201))) - 100;
                return .{ .move = .{ .id = id, .dx = dx, .dy = dy } };
            },
            4, 5 => {
                const id: i32 = @intCast(r.below(100000));
                const word = try gpa.alloc(u8, 4 + r.below(12));
                for (word) |*c| c.* = 'a' + @as(u8, @intCast(r.below(26)));
                return .{ .say = .{ .id = id, .word = word } };
            },
            6 => {
                const id: i32 = @intCast(r.below(100000));
                return .{ .quit = .{ .id = id, .code = @intCast(r.below(256)) } };
            },
            else => return .tick,
        }
    }
};

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    var random: Random = .{};
    const log = try init.gpa.alloc(Event, n);
    defer init.gpa.free(log);
    for (log) |*e| e.* = try random.event(init.gpa);
    defer for (log) |e| if (e == .say) init.gpa.free(e.say.word);

    var total: i64 = 0;
    for (0..10) |pass| {
        for (log) |e| total += e.weight(@intCast(pass));
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{}\n", .{total});
    try stdout.interface.flush();
}
