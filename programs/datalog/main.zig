// Datalog: compute the transitive closure of a random graph by semi-naive evaluation.
const std = @import("std");

const block = 64;

const Pair = struct { x: u32, y: u32 };

const SplitMix64 = struct {
    state: u64 = 0,

    fn next(r: *SplitMix64) u64 {
        r.state +%= 0x9e3779b97f4a7c15;
        var z = r.state;
        z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
        z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
        return z ^ (z >> 31);
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u32, args.next() orelse "1000", 10);

    var random: SplitMix64 = .{};
    var edge: std.AutoHashMap(u32, std.ArrayList(u32)) = .init(gpa);
    defer {
        var lists = edge.valueIterator();
        while (lists.next()) |list| list.deinit(gpa);
        edge.deinit();
    }
    var path: std.AutoHashMap(Pair, void) = .init(gpa);
    defer path.deinit();
    var delta: std.ArrayList(Pair) = .empty;
    defer delta.deinit(gpa);
    var checksum: u64 = 0;
    for (0..n) |i| {
        const x: u32 = @intCast(i);
        const start = x / block * block;
        const size = @min(n - start, block);
        for (0..random.next() % 3 + 1) |_| {
            const y: u32 = start + @as(u32, @intCast(random.next() % size));
            const successors = try edge.getOrPut(x);
            if (!successors.found_existing) successors.value_ptr.* = .empty;
            try successors.value_ptr.append(gpa, y);
            if (!(try path.getOrPut(.{ .x = x, .y = y })).found_existing) {
                try delta.append(gpa, .{ .x = x, .y = y });
                checksum +%= @as(u64, x) * y;
            }
        }
    }

    var rounds: u32 = 0;
    while (delta.items.len > 0) {
        rounds += 1;
        var fresh: std.ArrayList(Pair) = .empty;
        for (delta.items) |p| {
            for (edge.get(p.y).?.items) |z| {
                if (!(try path.getOrPut(.{ .x = p.x, .y = z })).found_existing) {
                    try fresh.append(gpa, .{ .x = p.x, .y = z });
                    checksum +%= @as(u64, p.x) * z;
                }
            }
        }
        delta.deinit(gpa);
        delta = fresh;
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {} {}\n", .{ path.count(), rounds, checksum });
    try stdout.interface.flush();
}
