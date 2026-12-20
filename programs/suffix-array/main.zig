// Suffix array: sort the suffixes of a generated text by prefix doubling, then find their common prefixes by Kasai's algorithm.
const std = @import("std");

fn nextRandom(state: *u64) u64 {
    state.* +%= 0x9e3779b97f4a7c15;
    var z = state.*;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

// Now and then a letter, and otherwise a copy of a stretch of the text so far.
fn generate(gpa: std.mem.Allocator, length: usize) ![]u8 {
    var text: std.ArrayList(u8) = try .initCapacity(gpa, length + 64);
    var state: u64 = 0;
    while (text.items.len < length) {
        const r = nextRandom(&state);
        if (text.items.len < 64 or r % 4 == 0) {
            text.appendAssumeCapacity('a' + @as(u8, @intCast(r / 4 % 4)));
        } else {
            const count: usize = @intCast(8 + r / 16 % 56);
            const from: usize = @intCast((r >> 32) % text.items.len);
            for (from..from + count) |i| text.appendAssumeCapacity(text.items[i]);
        }
    }
    text.shrinkRetainingCapacity(length);
    return text.toOwnedSlice(gpa);
}

// Sorts `order` stably by rank into `sa`; ranks are below `count.len`.
fn sortByRank(order: []const u32, rank: []const u32, count: []u32, sa: []u32) void {
    @memset(count, 0);
    for (rank) |r| count[r] += 1;
    for (1..count.len) |c| count[c] += count[c - 1];
    var j = order.len;
    while (j > 0) {
        j -= 1;
        const i = order[j];
        count[rank[i]] -= 1;
        sa[count[rank[i]]] = i;
    }
}

// Ranks count from 1, and a position past the end ranks 0.
fn suffixArray(gpa: std.mem.Allocator, text: []const u8) ![]u32 {
    const n = text.len;
    const sa = try gpa.alloc(u32, n);
    const order = try gpa.alloc(u32, n);
    defer gpa.free(order);
    var rank = try gpa.alloc(u32, n);
    defer gpa.free(rank);
    var next = try gpa.alloc(u32, n);
    defer gpa.free(next);
    const count = try gpa.alloc(u32, @max(n, 255) + 1);
    defer gpa.free(count);
    for (text, 0..) |b, i| {
        order[i] = @intCast(i);
        rank[i] = b;
    }
    sortByRank(order, rank, count[0..256], sa);
    var k: usize = 1;
    while (true) : (k *= 2) {
        // By the rank k further on: those past the end first, then in the order of sa.
        var m: usize = 0;
        for (n -| k..n) |i| {
            order[m] = @intCast(i);
            m += 1;
        }
        for (sa) |i| {
            if (i >= k) {
                order[m] = i - @as(u32, @intCast(k));
                m += 1;
            }
        }
        sortByRank(order, rank, count[0 .. rank[sa[n - 1]] + 1], sa);
        next[sa[0]] = 1;
        for (1..n) |j| {
            const a = sa[j - 1];
            const b = sa[j];
            const a_after = if (a + k < n) rank[a + k] else 0;
            const b_after = if (b + k < n) rank[b + k] else 0;
            next[b] = next[a] + @intFromBool(rank[a] != rank[b] or a_after != b_after);
        }
        std.mem.swap([]u32, &rank, &next);
        if (rank[sa[n - 1]] == n) return sa;
    }
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    const text = try generate(gpa, n);
    defer gpa.free(text);
    const sa = try suffixArray(gpa, text);
    defer gpa.free(sa);

    const rank = try gpa.alloc(usize, n);
    defer gpa.free(rank);
    for (sa, 0..) |i, r| rank[i] = r;
    var sum: u64 = 0;
    var largest: usize = 0;
    var h: usize = 0;
    for (0..n) |i| {
        if (rank[i] == 0) {
            h = 0;
            continue;
        }
        const j = sa[rank[i] - 1];
        while (i + h < n and j + h < n and text[i + h] == text[j + h]) h += 1;
        sum += h;
        largest = @max(largest, h);
        h -|= 1;
    }

    var checksum: u64 = 0xcbf29ce484222325;
    for (sa) |i| checksum = (checksum ^ i) *% 0x100000001b3;

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {}\n{}\n", .{ sum, largest, checksum });
    try stdout.interface.flush();
}
