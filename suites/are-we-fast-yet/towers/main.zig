// Towers: solve the towers of Hanoi for 13 disks, each disk a linked node, as many times as asked.
// This repo's Zig, after Are We Fast Yet's benchmarks/C++/src/towers.h (MIT),
// changed to take its number of iterations as an argument and to build and
// move the tower on other piles in each run.

const std = @import("std");

const Disk = struct {
    size: i32,
    next: ?*Disk = null,
};

const Towers = struct {
    gpa: std.mem.Allocator,
    piles: [3]?*Disk = .{ null, null, null },
    moves_done: i32 = 0,

    fn deinit(t: *Towers) void {
        for (t.piles) |top| {
            var disk = top;
            while (disk) |d| {
                disk = d.next;
                t.gpa.destroy(d);
            }
        }
    }

    fn pushDisk(t: *Towers, disk: *Disk, pile: usize) void {
        const top = t.piles[pile];
        if (top) |d| if (disk.size >= d.size) fail("Cannot put a big disk on a smaller one");
        disk.next = top;
        t.piles[pile] = disk;
    }

    fn popDiskFrom(t: *Towers, pile: usize) *Disk {
        const top = t.piles[pile] orelse fail("Attempting to remove a disk from an empty pile");
        t.piles[pile] = top.next;
        top.next = null;
        return top;
    }

    fn moveTopDisk(t: *Towers, from_pile: usize, to_pile: usize) void {
        t.pushDisk(t.popDiskFrom(from_pile), to_pile);
        t.moves_done += 1;
    }

    fn buildTowerAt(t: *Towers, pile: usize, disks: i32) !void {
        var i = disks;
        while (i >= 0) : (i -= 1) {
            const disk = try t.gpa.create(Disk);
            disk.* = .{ .size = i };
            t.pushDisk(disk, pile);
        }
    }

    fn moveDisks(t: *Towers, disks: i32, from_pile: usize, to_pile: usize) void {
        if (disks == 1) {
            t.moveTopDisk(from_pile, to_pile);
        } else {
            const other_pile = (3 - from_pile) - to_pile;
            t.moveDisks(disks - 1, from_pile, other_pile);
            t.moveTopDisk(from_pile, to_pile);
            t.moveDisks(disks - 1, other_pile, to_pile);
        }
    }
};

fn fail(message: []const u8) noreturn {
    std.debug.print("{s}\n", .{message});
    std.process.exit(1);
}

// Which piles the tower is built on and moved to turns with each run, so
// that no two runs are alike.
fn benchmark(gpa: std.mem.Allocator, run: usize) !i32 {
    const from_pile = run % 3;
    const to_pile = (run + 1) % 3;
    var t: Towers = .{ .gpa = gpa };
    defer t.deinit();
    try t.buildTowerAt(from_pile, 13);
    t.moves_done = 0;
    t.moveDisks(13, from_pile, to_pile);
    return t.moves_done;
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const iterations = try std.fmt.parseInt(i64, args.next() orelse return error.Usage, 10);

    var buf: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    var total: i64 = 0;
    for (0..@intCast(iterations)) |run| {
        const result = try benchmark(init.gpa, run);
        if (result != 8191) {
            try out.writeAll("Benchmark failed with incorrect result\n");
            try out.flush();
            std.process.exit(1);
        }
        total += result;
    }
    try out.print("ok\n{d}\n", .{total});
    try out.flush();
}
