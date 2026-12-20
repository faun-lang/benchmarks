// LRU: a cache of fixed capacity that evicts the least recently used entry.
const std = @import("std");

const capacity = 32768;
const keys = 65536;

const Entry = struct { key: u32 = 0, value: u32 = 0, previous: u32 = 0, next: u32 = 0 };

// The entries are linked by their indices in a list from the most recently
// used to the least, around entry 0, which holds no key.
const Lru = struct {
    entries: std.ArrayList(Entry),
    index: std.AutoHashMap(u32, u32),
    gpa: std.mem.Allocator,

    fn init(gpa: std.mem.Allocator) !Lru {
        var entries = try std.ArrayList(Entry).initCapacity(gpa, capacity + 1);
        entries.appendAssumeCapacity(.{});
        var index: std.AutoHashMap(u32, u32) = .init(gpa);
        try index.ensureTotalCapacity(capacity);
        return .{ .entries = entries, .index = index, .gpa = gpa };
    }

    fn deinit(c: *Lru) void {
        c.entries.deinit(c.gpa);
        c.index.deinit();
    }

    fn unlink(c: *Lru, e: u32) void {
        const entries = c.entries.items;
        entries[entries[e].previous].next = entries[e].next;
        entries[entries[e].next].previous = entries[e].previous;
    }

    fn pushFront(c: *Lru, e: u32) void {
        const entries = c.entries.items;
        entries[e].previous = 0;
        entries[e].next = entries[0].next;
        entries[entries[0].next].previous = e;
        entries[0].next = e;
    }

    fn get(c: *Lru, key: u32) ?u32 {
        const e = c.index.get(key) orelse return null;
        c.unlink(e);
        c.pushFront(e);
        return c.entries.items[e].value;
    }

    fn put(c: *Lru, key: u32, value: u32) !void {
        const slot = try c.index.getOrPut(key);
        if (slot.found_existing) {
            c.unlink(slot.value_ptr.*);
        } else if (c.entries.items.len <= capacity) {
            slot.value_ptr.* = @intCast(c.entries.items.len);
            try c.entries.append(c.gpa, .{});
        } else {
            slot.value_ptr.* = c.entries.items[0].previous;
            c.unlink(slot.value_ptr.*);
            // Removing a key leaves the others where they are.
            _ = c.index.remove(c.entries.items[slot.value_ptr.*].key);
        }
        const e = slot.value_ptr.*;
        c.entries.items[e] = .{ .key = key, .value = value };
        c.pushFront(e);
    }
};

// Knuth's MMIX generator.
const Lcg = struct {
    seed: u64 = 0,

    fn key(r: *Lcg) u32 {
        r.seed = r.seed *% 6364136223846793005 +% 1442695040888963407;
        return @intCast((r.seed >> 32) % keys);
    }
};

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const steps = try std.fmt.parseInt(u32, args.next() orelse "100000", 10);

    var cache = try Lru.init(init.gpa);
    defer cache.deinit();
    var random: Lcg = .{};
    var hits: u64 = 0;
    var misses: u64 = 0;
    var sum: u64 = 0;
    for (0..steps) |step| {
        if (cache.get(random.key())) |value| {
            hits += 1;
            sum += value;
        } else {
            misses += 1;
        }
        try cache.put(random.key(), @intCast(step));
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {} {}\n", .{ hits, misses, sum });
    try stdout.interface.flush();
}
