// Records: log events of four kinds and sizes, and add the log up four times.
// This repo's Zig, after Goose's bench/goose/records_var.goose (Apache-2.0): the
// log is a list of tagged unions, and a word is an allocation of its own.

const std = @import("std");
const Allocator = std.mem.Allocator;

/// The xorshift64 state after `x`.
fn next(x: u64) u64 {
    var v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    return v;
}

/// The states after a seed, each the next of the one before.
const Stream = struct {
    state: u64,

    fn init(seed: u64) Stream {
        return .{ .state = seed };
    }

    /// The next state.
    fn take(stream: *Stream) u64 {
        stream.state = next(stream.state);
        return stream.state;
    }

    /// The next state, reduced into [0, k).
    fn below(stream: *Stream, k: u64) u64 {
        return stream.take() % k;
    }
};

/// The lowercase letter a state picks.
fn letter(state: u64) u8 {
    return 'a' + @as(u8, @intCast(state % 26));
}

const passes = 4;

const Event = union(enum) {
    tick,
    move: struct { id: i32, dx: i16, dy: i16 },
    say: struct { id: i32, text: []u8 },
    quit: struct { id: i32, code: u8 },
};

fn word(gpa: Allocator, seed: u64) ![]u8 {
    var r: Stream = .init(seed);
    const w = try gpa.alloc(u8, 4 + r.below(12));
    for (w) |*c| c.* = letter(r.take());
    return w;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);

    var log: std.ArrayList(Event) = .empty;
    defer {
        for (log.items) |e| if (e == .say) gpa.free(e.say.text);
        log.deinit(gpa);
    }
    var r: Stream = .init(12345);
    for (0..n) |_| {
        const s = r.take();
        const k = s % 8;
        const id: i32 = @intCast((s >> 3) % 100000);
        try log.append(gpa, if (k < 4)
            .{ .move = .{ .id = id, .dx = @intCast(@as(i64, @intCast((s >> 20) % 201)) - 100), .dy = @intCast(@as(i64, @intCast((s >> 40) % 201)) - 100) } }
        else if (k < 6)
            .{ .say = .{ .id = id, .text = try word(gpa, s) } }
        else if (k < 7)
            .{ .quit = .{ .id = id, .code = @intCast((s >> 20) % 256) } }
        else
            .tick);
    }

    var total: i64 = 0;
    for (0..passes) |_| {
        for (log.items) |e| {
            total += switch (e) {
                .tick => 1,
                .move => |m| @as(i64, m.id) + m.dx + m.dy,
                .say => |say| @as(i64, say.id) + @as(i64, @intCast(say.text.len)) + say.text[0],
                .quit => |q| @as(i64, q.id) + q.code,
            };
        }
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n", .{ log.items.len, total });
    try stdout.interface.flush();
}
