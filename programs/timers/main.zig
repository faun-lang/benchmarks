// Timers: fire the earliest of many timers and set it again, over and over, putting off others as it goes.
const std = @import("std");

const tasks = 50000;

const Timer = struct {
    time: u64,
    task: u64,

    // By time, and then by task.
    fn order(a: Timer, b: Timer) std.math.Order {
        return std.math.order(a.time, b.time).differ() orelse std.math.order(a.task, b.task);
    }
};

const Treap = std.Treap(Timer, Timer.order);

fn set(timers: *Treap, node: *Treap.Node, timer: Timer) void {
    var slot = timers.getEntryFor(timer);
    slot.set(node);
}

fn cancel(timers: *Treap, node: *Treap.Node) void {
    var slot = timers.getEntryForExisting(node);
    slot.set(null);
}

fn mix(i: u64) u64 {
    var z = i +% 0x9e3779b97f4a7c15;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(u64, args.next() orelse "1000", 10);

    // The treap links nodes that the program keeps, one for each task.
    const nodes = try init.gpa.alloc(Treap.Node, tasks);
    defer init.gpa.free(nodes);
    var timers: Treap = .{};
    for (nodes, 0..) |*node, task| set(&timers, node, .{ .time = mix(task) % 1_000_000, .task = task });

    var now: u64 = 0;
    var checksum: u64 = 0;
    for (0..n) |j| {
        const first = timers.getMin() orelse break;
        const task = first.key.task;
        now = first.key.time;
        checksum = checksum *% 31 +% task;
        cancel(&timers, first);
        set(&timers, first, .{ .time = now + mix(tasks + 2 * j) % 1_000_000 + 1, .task = task });

        const s = mix(tasks + 1 + 2 * j);
        const other = (s >> 32) % tasks;
        cancel(&timers, &nodes[other]);
        set(&timers, &nodes[other], .{ .time = now + s % 1_000_000 + 1, .task = other });
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {}\n", .{ now, checksum });
    try stdout.interface.flush();
}
