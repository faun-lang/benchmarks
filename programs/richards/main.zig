// Richards: simulate an operating system's scheduler passing packets between tasks.
const std = @import("std");

// A task's identity is also its priority: a higher one runs first.
const idler = 0;
const worker = 1;
const handler_a = 2;
const handler_b = 3;
const device_a = 4;
const device_b = 5;

const Packet = struct {
    next: ?*Packet = null,
    // The task it is sent to, and once queued, the task that sent it.
    task: usize,
    is_work: bool,
    datum: usize = 0,
    data: [4]u8 = .{ 0, 0, 0, 0 },
};

const Task = struct {
    waiting: bool = true,
    holding: bool = false,
    input: ?*Packet = null,
    // What each kind of task keeps between its runs.
    control: u32 = 0, // the idler
    count: usize = 0, // the idler and the worker
    destination: usize = 0, // the worker
    work_queue: ?*Packet = null, // a handler
    device_queue: ?*Packet = null, // a handler
    pending: ?*Packet = null, // a device
};

var tasks: [6]Task = undefined;
var current: usize = 0;
var queued: usize = 0;
var held: usize = 0;

fn append(queue: ?*Packet, packet: *Packet) *Packet {
    packet.next = null;
    const head = queue orelse return packet;
    var last = head;
    while (last.next) |next| last = next;
    last.next = packet;
    return head;
}

fn wait() ?usize {
    tasks[current].waiting = true;
    return current;
}

fn hold() ?usize {
    held += 1;
    tasks[current].holding = true;
    return if (current > 0) current - 1 else null;
}

fn release(task: usize) ?usize {
    tasks[task].holding = false;
    return @max(task, current);
}

// A task sent a packet runs next if it had none queued and comes first.
fn send(packet: *Packet) ?usize {
    const task = packet.task;
    queued += 1;
    packet.task = current;
    const had_none = tasks[task].input == null;
    tasks[task].input = append(tasks[task].input, packet);
    return if (had_none) @max(task, current) else current;
}

fn runIdler(t: *Task) ?usize {
    t.count -= 1;
    if (t.count == 0) return hold();
    if (t.control % 2 == 0) {
        t.control /= 2;
        return release(device_a);
    }
    t.control = t.control / 2 ^ 53256;
    return release(device_b);
}

// Fills a work packet with the next four letters and sends it to the other handler.
fn runWorker(t: *Task, packet: ?*Packet) ?usize {
    const work = packet orelse return wait();
    t.destination = if (t.destination == handler_a) handler_b else handler_a;
    work.task = t.destination;
    work.datum = 0;
    for (&work.data) |*letter| {
        t.count = t.count % 26 + 1;
        letter.* = @intCast('A' + t.count - 1);
    }
    return send(work);
}

// Gives a device packet the next letter of the first work packet and sends it
// on, and sends a work packet with no letters left back to the worker.
fn runHandler(t: *Task, packet: ?*Packet) ?usize {
    if (packet) |p| {
        if (p.is_work) {
            t.work_queue = append(t.work_queue, p);
        } else {
            t.device_queue = append(t.device_queue, p);
        }
    }
    const work = t.work_queue orelse return wait();
    if (work.datum == 4) {
        t.work_queue = work.next;
        return send(work);
    }
    const device = t.device_queue orelse return wait();
    t.device_queue = device.next;
    device.datum = work.data[work.datum];
    work.datum += 1;
    return send(device);
}

// Keeps a packet until the idler releases the device, then sends it back.
fn runDevice(t: *Task, packet: ?*Packet) ?usize {
    if (packet) |p| {
        t.pending = p;
        return hold();
    }
    const pending = t.pending orelse return wait();
    t.pending = null;
    return send(pending);
}

fn run(task: usize) ?usize {
    const t = &tasks[task];
    var packet: ?*Packet = null;
    if (t.waiting) {
        if (t.input) |input| {
            packet = input;
            t.input = input.next;
            t.waiting = false;
        }
    }
    current = task;
    return switch (task) {
        idler => runIdler(t),
        worker => runWorker(t, packet),
        handler_a, handler_b => runHandler(t, packet),
        else => runDevice(t, packet),
    };
}

fn packets(gpa: std.mem.Allocator, count: usize, task: usize, is_work: bool) !*Packet {
    var queue: ?*Packet = null;
    for (0..count) |_| {
        const packet = try gpa.create(Packet);
        packet.* = .{ .task = task, .is_work = is_work };
        queue = append(queue, packet);
    }
    return queue.?;
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const count = try std.fmt.parseInt(usize, args.next() orelse "10000", 10);

    tasks = .{
        .{ .waiting = false, .control = 1, .count = count },
        .{ .input = try packets(init.gpa, 2, worker, true), .destination = handler_a },
        .{ .input = try packets(init.gpa, 3, device_a, false) },
        .{ .input = try packets(init.gpa, 3, device_b, false) },
        .{},
        .{},
    };

    var task: ?usize = device_b;
    while (task) |id| {
        const t = &tasks[id];
        task = if (t.holding or (t.waiting and t.input == null))
            (if (id > 0) id - 1 else null)
        else
            run(id);
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {}\n", .{ queued, held });
    try stdout.interface.flush();
}
