// Hashmap: put, delete and look up keys in a hash table of its own, open addressing with linear probing.
const std = @import("std");

const Slot = union(enum) {
    empty,
    full: struct { key: u64, value: u64 },
    deleted,
};

const Table = struct {
    slots: []Slot,
    used: usize = 0,
    gpa: std.mem.Allocator,

    fn init(gpa: std.mem.Allocator, capacity: usize) !Table {
        const slots = try gpa.alloc(Slot, capacity);
        @memset(slots, .empty);
        return .{ .slots = slots, .gpa = gpa };
    }

    // The slot that holds `key`, or else the empty slot where it would go.
    fn probe(t: *const Table, key: u64) *Slot {
        const mask = t.slots.len - 1;
        var i = mix(key) & mask;
        while (true) : (i = (i + 1) & mask) {
            switch (t.slots[i]) {
                .empty => return &t.slots[i],
                .full => |full| if (full.key == key) return &t.slots[i],
                .deleted => {},
            }
        }
    }

    fn put(t: *Table, key: u64, value: u64) error{OutOfMemory}!void {
        if (t.used * 10 >= t.slots.len * 7) try t.grow();
        const slot = t.probe(key);
        if (slot.* == .empty) t.used += 1;
        slot.* = .{ .full = .{ .key = key, .value = value } };
    }

    fn grow(t: *Table) error{OutOfMemory}!void {
        const old = t.slots;
        t.* = try Table.init(t.gpa, old.len * 2);
        for (old) |slot| {
            if (slot == .full) try t.put(slot.full.key, slot.full.value);
        }
        t.gpa.free(old);
    }

    fn delete(t: *Table, key: u64) void {
        const slot = t.probe(key);
        if (slot.* == .full) slot.* = .deleted;
    }
};

// SplitMix64's finalizer.
fn mix(key: u64) u64 {
    var z = key;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u64, args.next() orelse "1000", 10);

    var table = try Table.init(init.gpa, 16);
    defer init.gpa.free(table.slots);
    for (0..n) |key| try table.put(key, 2 * key);
    var even: u64 = 0;
    while (even < n) : (even += 2) table.delete(even);
    for (n..n + n / 2) |key| try table.put(key, 2 * key);

    var found: u64 = 0;
    var sum: u64 = 0;
    for (0..n + n / 2) |key| {
        switch (table.probe(key).*) {
            .full => |full| {
                found += 1;
                sum += full.value;
            },
            else => {},
        }
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {}\n", .{ found, sum });
    try stdout.interface.flush();
}
