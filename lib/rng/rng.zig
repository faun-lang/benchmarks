//! Xorshift64, the generator every Goose benchmark draws its input from:
//! Goose's bench/goose/rng.goose at 052dc6f (Apache-2.0), with the stream of
//! states and the letters its programs each spell out. Every language steps
//! the same generator, so each builds the same input and prints the same
//! checksums. languages.toml makes this file the module `rng`.

/// The state after `x`.
pub fn next(x: u64) u64 {
    var v = x;
    v ^= v << 13;
    v ^= v >> 7;
    v ^= v << 17;
    return v;
}

/// The states after a seed, each the next of the one before.
pub const Stream = struct {
    state: u64,

    pub fn init(seed: u64) Stream {
        return .{ .state = seed };
    }

    /// The next state.
    pub fn take(stream: *Stream) u64 {
        stream.state = next(stream.state);
        return stream.state;
    }

    /// The next state, reduced into [0, k).
    pub fn below(stream: *Stream, k: u64) u64 {
        return stream.take() % k;
    }
};

/// The lowercase letter a state picks.
pub fn letter(state: u64) u8 {
    return 'a' + @as(u8, @intCast(state % 26));
}

test next {
    const std = @import("std");
    try std.testing.expectEqual(1082269761, next(1));
    try std.testing.expectEqual('b', letter(27));
}
