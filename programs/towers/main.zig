// Towers: solve the towers of Hanoi again and again, each pile a linked stack of disks.
const std = @import("std");

const Disk = struct {
    size: usize,
    below: ?*Disk = null,
};

const Towers = struct {
    piles: [3]?*Disk = .{ null, null, null },
    moves: usize = 0,

    fn put(t: *Towers, pile: usize, disk: *Disk) void {
        if (t.piles[pile]) |top| {
            if (disk.size > top.size) @panic("a larger disk on a smaller one");
        }
        disk.below = t.piles[pile];
        t.piles[pile] = disk;
    }

    fn take(t: *Towers, pile: usize) ?*Disk {
        const disk = t.piles[pile] orelse return null;
        t.piles[pile] = disk.below;
        return disk;
    }

    fn move(t: *Towers, disks: usize, from: usize, to: usize) void {
        if (disks == 0) return;
        const via = 3 - from - to;
        t.move(disks - 1, from, via);
        t.put(to, t.take(from).?);
        t.moves += 1;
        t.move(disks - 1, via, to);
    }
};

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const runs = try std.fmt.parseInt(usize, args.next() orelse "1", 10);

    var towers: Towers = .{};
    var sizes: usize = 0;
    for (0..runs) |run| {
        var size = run + 13;
        while (size > run) {
            size -= 1;
            const disk = try init.gpa.create(Disk);
            disk.* = .{ .size = size };
            towers.put(0, disk);
        }
        towers.move(13, 0, 1);
        while (towers.take(1)) |disk| {
            sizes += disk.size;
            init.gpa.destroy(disk);
        }
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {}\n", .{ towers.moves, sizes });
    try stdout.interface.flush();
}
