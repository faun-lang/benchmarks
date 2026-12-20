// Gorilla: compress generated time series by delta-of-delta and XOR into bits, decompress it, and check the round trip.
const std = @import("std");

fn nextRandom(state: *u64) u64 {
    state.* +%= 0x9e3779b97f4a7c15;
    var z = state.*;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

// The window of meaningful bits the last value wrote, as its leading and trailing zeros.
const Window = struct { leading: u7, trailing: u7 };

// Bits written into 64-bit words, most significant first.
const Bits = struct {
    words: std.ArrayList(u64) = .empty,
    length: usize = 0,

    fn put(self: *Bits, gpa: std.mem.Allocator, value: u64, width: u7) !void {
        const free: u7 = @intCast(64 - self.length % 64);
        if (free == 64) try self.words.append(gpa, 0);
        const last = &self.words.items[self.words.items.len - 1];
        if (width <= free) {
            last.* |= value << @intCast(free - width);
        } else {
            last.* |= value >> @intCast(width - free);
            try self.words.append(gpa, value << @intCast(64 - (width - free)));
        }
        self.length += width;
    }

    // A delta of delta between -63 and 64 takes 7 bits, up to 256 9 bits, up to 2048 12 bits, and any other 32.
    fn putDelta(self: *Bits, gpa: std.mem.Allocator, d: i64) !void {
        const field: u64 = @bitCast(d);
        if (d == 0) {
            try self.put(gpa, 0, 1);
        } else if (d >= -63 and d <= 64) {
            try self.put(gpa, 2, 2);
            try self.put(gpa, field & 0x7f, 7);
        } else if (d >= -255 and d <= 256) {
            try self.put(gpa, 6, 3);
            try self.put(gpa, field & 0x1ff, 9);
        } else if (d >= -2047 and d <= 2048) {
            try self.put(gpa, 14, 4);
            try self.put(gpa, field & 0xfff, 12);
        } else {
            try self.put(gpa, 15, 4);
            try self.put(gpa, field & 0xffffffff, 32);
        }
    }

    fn putXor(self: *Bits, gpa: std.mem.Allocator, x: u64, window: *Window) !void {
        if (x == 0) return self.put(gpa, 0, 1);
        const leading: u7 = @min(@clz(x), 31);
        const trailing: u7 = @ctz(x);
        if (leading >= window.leading and trailing >= window.trailing) {
            try self.put(gpa, 2, 2);
        } else {
            try self.put(gpa, 3, 2);
            try self.put(gpa, leading, 5);
            try self.put(gpa, (64 - leading - trailing) % 64, 6);
            window.* = .{ .leading = leading, .trailing = trailing };
        }
        try self.put(gpa, x >> @intCast(window.trailing), 64 - window.leading - window.trailing);
    }
};

const Reader = struct {
    words: []const u64,
    position: usize = 0,

    fn get(self: *Reader, width: u7) u64 {
        const offset: u6 = @intCast(self.position % 64);
        const free = 64 - @as(u7, offset);
        const index = self.position / 64;
        self.position += width;
        const word = self.words[index] << offset;
        if (width <= free) return word >> @intCast(64 - width);
        const rest = width - free;
        return word >> offset << @intCast(rest) | self.words[index + 1] >> @intCast(64 - rest);
    }

    fn getSigned(self: *Reader, width: u6) i64 {
        const field: i64 = @intCast(self.get(width));
        const half = @as(i64, 1) << (width - 1);
        return if (field > half) field - 2 * half else field;
    }

    fn getDelta(self: *Reader) i64 {
        if (self.get(1) == 0) return 0;
        if (self.get(1) == 0) return self.getSigned(7);
        if (self.get(1) == 0) return self.getSigned(9);
        if (self.get(1) == 0) return self.getSigned(12);
        return self.getSigned(32);
    }

    fn getXor(self: *Reader, window: *Window) u64 {
        if (self.get(1) == 0) return 0;
        if (self.get(1) == 1) {
            const leading: u7 = @intCast(self.get(5));
            var length: u7 = @intCast(self.get(6));
            if (length == 0) length = 64;
            window.* = .{ .leading = leading, .trailing = 64 - leading - length };
        }
        return self.get(64 - window.leading - window.trailing) << @intCast(window.trailing);
    }
};

fn compress(gpa: std.mem.Allocator, times: []const i64, values: []const f64) !Bits {
    var bits: Bits = .{};
    try bits.put(gpa, @bitCast(times[0]), 64);
    try bits.put(gpa, @bitCast(values[0]), 64);
    var delta: i64 = 0;
    var window: Window = .{ .leading = 64, .trailing = 64 };
    for (1..times.len) |i| {
        const next = times[i] - times[i - 1];
        try bits.putDelta(gpa, next - delta);
        delta = next;
        try bits.putXor(gpa, @as(u64, @bitCast(values[i])) ^ @as(u64, @bitCast(values[i - 1])), &window);
    }
    return bits;
}

fn decompress(words: []const u64, times: []i64, values: []f64) void {
    var reader: Reader = .{ .words = words };
    times[0] = @bitCast(reader.get(64));
    var value = reader.get(64);
    values[0] = @bitCast(value);
    var delta: i64 = 0;
    var window: Window = .{ .leading = 0, .trailing = 0 };
    for (1..times.len) |i| {
        delta += reader.getDelta();
        times[i] = times[i - 1] + delta;
        value ^= reader.getXor(&window);
        values[i] = @bitCast(value);
    }
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1", 10);

    const times = try gpa.alloc(i64, n);
    defer gpa.free(times);
    const values = try gpa.alloc(f64, n);
    defer gpa.free(values);
    var state: u64 = 0;
    var time: i64 = 1_700_000_000;
    var eighths: i64 = 80_000;
    for (times, values) |*t, *v| {
        const r = nextRandom(&state);
        time += switch (r % 16) {
            0...11 => 60,
            12...14 => 40 + @as(i64, @intCast(r / 16 % 41)),
            else => 60 + @as(i64, @intCast(r / 16 % 4000)),
        };
        const s = nextRandom(&state);
        if (s % 4 != 0) eighths += @as(i64, @intCast(s / 4 % 33)) - 16;
        t.* = time;
        v.* = @as(f64, @floatFromInt(eighths)) / 8;
    }

    var bits = try compress(gpa, times, values);
    defer bits.words.deinit(gpa);
    const restored_times = try gpa.alloc(i64, n);
    defer gpa.free(restored_times);
    const restored_values = try gpa.alloc(f64, n);
    defer gpa.free(restored_values);
    decompress(bits.words.items, restored_times, restored_values);
    if (!std.mem.eql(i64, times, restored_times) or !std.mem.eql(f64, values, restored_values)) @panic("the round trip changed the samples");
    var checksum: u64 = 0;
    for (restored_times, restored_values) |t, v| checksum +%= @as(u64, @bitCast(t)) ^ @as(u64, @bitCast(v));

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{}\n{}\n", .{ bits.length, checksum });
    try stdout.interface.flush();
}
