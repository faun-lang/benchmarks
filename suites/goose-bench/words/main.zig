// Words: count how often each word of a text appears, in a hash map.
// This repo's Zig, after Goose's bench/goose/words_dictionary.goose
// (Apache-2.0): the standard string map, its keys being parts of the text.
//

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

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u64, args.next() orelse return error.Usage, 10);
    const vocab = n / 10 + 16;

    // A vocabulary of words, indexed randomly to build the text.
    var r: Stream = .init(12345);
    const dict = try gpa.alloc([]u8, vocab);
    defer {
        for (dict) |w| gpa.free(w);
        gpa.free(dict);
    }
    for (dict) |*w| {
        w.* = try gpa.alloc(u8, 3 + r.below(12));
        for (w.*) |*c| c.* = letter(r.take());
    }
    // A text of n words drawn with a skew towards the front of the vocabulary.
    var text: std.ArrayList(u8) = .empty;
    defer text.deinit(gpa);
    for (0..n) |_| {
        const a = r.below(vocab);
        try text.appendSlice(gpa, dict[a * a / vocab]);
        try text.append(gpa, ' ');
    }

    var counts: std.StringHashMap(i32) = .init(gpa);
    defer counts.deinit();
    var words: usize = 0;
    var split = std.mem.tokenizeScalar(u8, text.items, ' ');
    while (split.next()) |w| : (words += 1) {
        const entry = try counts.getOrPut(w);
        entry.value_ptr.* = if (entry.found_existing) entry.value_ptr.* + 1 else 1;
    }
    var total: i64 = 0;
    var it = counts.iterator();
    while (it.next()) |entry| {
        const k = entry.key_ptr.*;
        total += @as(i64, entry.value_ptr.*) * (@as(i64, @intCast(k.len)) + k[0]);
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n{d}\n{d}\n", .{ words, counts.count(), total });
    try stdout.interface.flush();
}
