// String list: split a text into words that own their bytes, and scan them four times.
// This repo's Zig, after Goose's bench/goose/strlist.goose (Apache-2.0): each
// word is copied into an allocation of its own.

const std = @import("std");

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

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse return error.Usage, 10);

    var text: std.ArrayList(u8) = .empty;
    defer text.deinit(gpa);
    var r: Stream = .init(12345);
    for (0..n) |_| {
        const length = 3 + r.below(18);
        for (0..length) |_| try text.append(gpa, letter(r.take()));
        try text.append(gpa, ' ');
    }

    var words: std.ArrayList([]u8) = .empty;
    defer {
        for (words.items) |word| gpa.free(word);
        words.deinit(gpa);
    }
    var split = std.mem.tokenizeScalar(u8, text.items, ' ');
    while (split.next()) |word| try words.append(gpa, try gpa.dupe(u8, word));

    var total: i64 = 0;
    for (0..passes) |_| {
        for (words.items) |w| total += @as(i64, @intCast(w.len)) + w[0] + w[w.len - 1];
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n", .{ words.items.len, total });
    try stdout.interface.flush();
}
