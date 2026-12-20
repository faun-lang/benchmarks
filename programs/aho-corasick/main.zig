// Aho-Corasick: find every occurrence of many generated patterns in a generated text with one automaton.
const std = @import("std");

const letters = 8;
const patterns = 2000;

fn nextRandom(state: *u64) u64 {
    state.* +%= 0x9e3779b97f4a7c15;
    var z = state.*;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);
    var state: u64 = 0;

    // The trie: node 0 is the root, and a child of 0 means none, since the root is no one's child.
    var next: std.ArrayList(u32) = .empty;
    defer next.deinit(gpa);
    try next.appendNTimes(gpa, 0, letters);
    var outputs: std.ArrayList(u64) = .empty;
    defer outputs.deinit(gpa);
    try outputs.append(gpa, 0);
    var ending: [patterns]usize = undefined;
    for (&ending) |*end| {
        const length = 4 + nextRandom(&state) % 8;
        var node: usize = 0;
        for (0..length) |_| {
            const c: usize = @intCast(nextRandom(&state) % letters);
            if (next.items[node * letters + c] == 0) {
                next.items[node * letters + c] = @intCast(outputs.items.len);
                try next.appendNTimes(gpa, 0, letters);
                try outputs.append(gpa, 0);
            }
            node = next.items[node * letters + c];
        }
        end.* = node;
        outputs.items[node] += 1;
    }

    // Breadth first, so a node's failure is settled before its children's;
    // a missing child becomes the failure's child, which makes `next` a complete automaton.
    const nodes = outputs.items.len;
    const fail = try gpa.alloc(usize, nodes);
    defer gpa.free(fail);
    @memset(fail, 0);
    var queue: std.ArrayList(usize) = try .initCapacity(gpa, nodes);
    defer queue.deinit(gpa);
    for (next.items[0..letters]) |child| {
        if (child != 0) queue.appendAssumeCapacity(child);
    }
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const node = queue.items[head];
        outputs.items[node] += outputs.items[fail[node]];
        for (0..letters) |c| {
            const by_fail = next.items[fail[node] * letters + c];
            const child = next.items[node * letters + c];
            if (child == 0) {
                next.items[node * letters + c] = by_fail;
            } else {
                fail[child] = by_fail;
                queue.appendAssumeCapacity(child);
            }
        }
    }

    const text = try gpa.alloc(u8, n);
    defer gpa.free(text);
    var at: usize = 0;
    while (at < n) : (at += 8) {
        const bytes = std.mem.toBytes(std.mem.nativeToLittle(u64, nextRandom(&state)));
        for (bytes, 0..) |byte, i| {
            if (at + i < n) text[at + i] = byte & 7;
        }
    }

    var matches: u64 = 0;
    const visits = try gpa.alloc(u64, nodes);
    defer gpa.free(visits);
    @memset(visits, 0);
    var node: usize = 0;
    for (text) |letter| {
        node = next.items[node * letters + letter];
        matches += outputs.items[node];
        visits[node] += 1;
    }

    // Each visit to a node is a visit to every node on its failure chain; deepest first.
    var i = queue.items.len;
    while (i > 0) {
        i -= 1;
        visits[fail[queue.items[i]]] += visits[queue.items[i]];
    }
    var checksum: u64 = 0;
    for (ending) |end| checksum = checksum *% 31 +% visits[end];

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{}\n{}\n", .{ matches, checksum });
    try stdout.interface.flush();
}
