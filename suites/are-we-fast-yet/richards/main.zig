// Richards: an operating system's scheduler, simulated, run N times over.
// This repo's Zig, after Are We Fast Yet's benchmarks/C++/src/richards.h (Mario
// Wolczko's terms, see AWFY's LICENSE.md), changed to take its number of runs
// as an argument, to print its counts, and to leave out its tracing. Each
// run's counts go on from the last run's. A task's record is a tagged union
// that run switches on, where the C has a function pointer.

const std = @import("std");

const idler = 0;
const worker = 1;
const handler_a = 2;
const handler_b = 3;
const device_a = 4;
const device_b = 5;
const num_types = 6;

const PacketKind = enum { device, work };
const data_size = 4;
const max_packets = 8;

const Packet = struct {
    link: ?*Packet,
    identity: usize,
    kind: PacketKind,
    datum: usize = 0,
    data: [data_size]u8 = .{ 0, 0, 0, 0 },
};

const TaskState = struct {
    packet_pending: bool,
    task_waiting: bool,
    task_holding: bool,

    const running: TaskState = .{ .packet_pending = false, .task_waiting = false, .task_holding = false };
    const waiting: TaskState = .{ .packet_pending = false, .task_waiting = true, .task_holding = false };
    const waiting_with_packet: TaskState = .{ .packet_pending = true, .task_waiting = true, .task_holding = false };

    fn isTaskHoldingOrWaiting(t: TaskState) bool {
        return t.task_holding or (!t.packet_pending and t.task_waiting);
    }

    fn isWaitingWithPacket(t: TaskState) bool {
        return t.packet_pending and t.task_waiting and !t.task_holding;
    }
};

const TaskData = union(enum) {
    device: struct { pending: ?*Packet = null },
    handler: struct { work_in: ?*Packet = null, device_in: ?*Packet = null },
    idler: struct { control: i32 = 1, count: i32 = 10000 },
    worker: struct { destination: usize = handler_a, count: u8 = 0 },
};

const TaskControlBlock = struct {
    state: TaskState,
    link: ?*TaskControlBlock,
    identity: usize,
    priority: i32,
    input: ?*Packet,
    data: TaskData,

    fn addInputAndCheckPriority(t: *TaskControlBlock, packet: *Packet, old_task: *TaskControlBlock) *TaskControlBlock {
        if (t.input) |input| {
            t.input = append(packet, input);
        } else {
            t.input = packet;
            t.state.packet_pending = true;
            if (t.priority > old_task.priority) return t;
        }
        return old_task;
    }
};

fn append(packet: *Packet, queue_head: ?*Packet) *Packet {
    packet.link = null;
    const head = queue_head orelse return packet;
    var mouse = head;
    while (mouse.link) |link| mouse = link;
    mouse.link = packet;
    return head;
}

const Scheduler = struct {
    gpa: std.mem.Allocator,
    task_list: ?*TaskControlBlock = null,
    current_task: ?*TaskControlBlock = null,
    current_task_identity: usize = 0,
    task_table: [num_types]?*TaskControlBlock = @splat(null),
    queue_packet_count: i64,
    hold_count: i64,
    packets: [max_packets]*Packet = undefined,
    packet_count: usize = 0,

    fn deinit(s: *Scheduler) void {
        var task = s.task_list;
        while (task) |t| {
            task = t.link;
            s.gpa.destroy(t);
        }
        for (s.packets[0..s.packet_count]) |p| s.gpa.destroy(p);
    }

    fn current(s: *Scheduler) *TaskControlBlock {
        return s.current_task.?;
    }

    fn runTask(s: *Scheduler, t: *TaskControlBlock) ?*TaskControlBlock {
        var message: ?*Packet = null;
        if (t.state.isWaitingWithPacket()) {
            const m = t.input.?;
            message = m;
            t.input = m.link;
            if (t.input == null) {
                t.state = .running;
            } else {
                t.state = .{ .packet_pending = true, .task_waiting = false, .task_holding = false };
            }
        }
        return switch (t.data) {
            .device => |*d| s.deviceFn(message, d),
            .handler => |*d| s.handlerFn(message, d),
            .idler => |*d| s.idlerFn(d),
            .worker => |*d| s.workerFn(message, d),
        };
    }

    fn findTask(s: *Scheduler, identity: usize) *TaskControlBlock {
        return s.task_table[identity] orelse {
            std.debug.print("findTask failed\n", .{});
            std.process.exit(1);
        };
    }

    fn holdSelf(s: *Scheduler) ?*TaskControlBlock {
        s.hold_count += 1;
        s.current().state.task_holding = true;
        return s.current().link;
    }

    fn queuePacket(s: *Scheduler, packet: *Packet) *TaskControlBlock {
        const t = s.findTask(packet.identity);
        s.queue_packet_count += 1;
        packet.link = null;
        packet.identity = s.current_task_identity;
        return t.addInputAndCheckPriority(packet, s.current());
    }

    fn release(s: *Scheduler, identity: usize) *TaskControlBlock {
        const t = s.findTask(identity);
        t.state.task_holding = false;
        if (t.priority > s.current().priority) return t;
        return s.current();
    }

    fn markWaiting(s: *Scheduler) *TaskControlBlock {
        s.current().state.task_waiting = true;
        return s.current();
    }

    fn deviceFn(s: *Scheduler, work: ?*Packet, d: anytype) ?*TaskControlBlock {
        if (work) |w| {
            d.pending = w;
            return s.holdSelf();
        }
        const pending = d.pending orelse return s.markWaiting();
        d.pending = null;
        return s.queuePacket(pending);
    }

    fn handlerFn(s: *Scheduler, work: ?*Packet, d: anytype) ?*TaskControlBlock {
        if (work) |w| {
            if (w.kind == .work) {
                d.work_in = append(w, d.work_in);
            } else {
                d.device_in = append(w, d.device_in);
            }
        }
        const work_packet = d.work_in orelse return s.markWaiting();
        const count = work_packet.datum;
        if (count >= data_size) {
            d.work_in = work_packet.link;
            return s.queuePacket(work_packet);
        }
        const device_packet = d.device_in orelse return s.markWaiting();
        d.device_in = device_packet.link;
        device_packet.datum = work_packet.data[count];
        work_packet.datum = count + 1;
        return s.queuePacket(device_packet);
    }

    fn idlerFn(s: *Scheduler, d: anytype) ?*TaskControlBlock {
        d.count -= 1;
        if (d.count == 0) return s.holdSelf();
        if (d.control & 1 == 0) {
            d.control = @divTrunc(d.control, 2);
            return s.release(device_a);
        }
        d.control = @divTrunc(d.control, 2) ^ 53256;
        return s.release(device_b);
    }

    fn workerFn(s: *Scheduler, work: ?*Packet, d: anytype) ?*TaskControlBlock {
        const w = work orelse return s.markWaiting();
        d.destination = if (d.destination == handler_a) handler_b else handler_a;
        w.identity = d.destination;
        w.datum = 0;
        for (&w.data) |*x| {
            d.count += 1;
            if (d.count > 26) d.count = 1;
            x.* = 65 + d.count - 1;
        }
        return s.queuePacket(w);
    }

    fn createTask(s: *Scheduler, identity: usize, priority: i32, work: ?*Packet, state: TaskState, data: TaskData) !void {
        const t = try s.gpa.create(TaskControlBlock);
        t.* = .{ .state = state, .link = s.task_list, .identity = identity, .priority = priority, .input = work, .data = data };
        s.task_list = t;
        s.task_table[identity] = t;
    }

    fn createPacket(s: *Scheduler, link: ?*Packet, identity: usize, kind: PacketKind) !*Packet {
        const p = try s.gpa.create(Packet);
        p.* = .{ .link = link, .identity = identity, .kind = kind };
        s.packets[s.packet_count] = p;
        s.packet_count += 1;
        return p;
    }

    fn schedule(s: *Scheduler) void {
        s.current_task = s.task_list;
        while (s.current_task) |t| {
            if (t.state.isTaskHoldingOrWaiting()) {
                s.current_task = t.link;
            } else {
                s.current_task_identity = t.identity;
                s.current_task = s.runTask(t);
            }
        }
    }

    // The counts go on from those the scheduler starts with.
    fn start(s: *Scheduler) !bool {
        const queued = s.queue_packet_count;
        const held = s.hold_count;
        try s.createTask(idler, 0, null, .running, .{ .idler = .{} });

        var work_q = try s.createPacket(null, worker, .work);
        work_q = try s.createPacket(work_q, worker, .work);
        try s.createTask(worker, 1000, work_q, .waiting_with_packet, .{ .worker = .{} });

        work_q = try s.createPacket(null, device_a, .device);
        work_q = try s.createPacket(work_q, device_a, .device);
        work_q = try s.createPacket(work_q, device_a, .device);
        try s.createTask(handler_a, 2000, work_q, .waiting_with_packet, .{ .handler = .{} });

        work_q = try s.createPacket(null, device_b, .device);
        work_q = try s.createPacket(work_q, device_b, .device);
        work_q = try s.createPacket(work_q, device_b, .device);
        try s.createTask(handler_b, 3000, work_q, .waiting_with_packet, .{ .handler = .{} });

        try s.createTask(device_a, 4000, null, .waiting, .{ .device = .{} });
        try s.createTask(device_b, 5000, null, .waiting, .{ .device = .{} });

        s.schedule();

        return s.queue_packet_count - queued == 23246 and s.hold_count - held == 9297;
    }
};

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const runs = try std.fmt.parseInt(i64, args.next() orelse return error.Usage, 10);

    var verified = true;
    var queued: i64 = 0;
    var held: i64 = 0;
    for (0..@intCast(runs)) |_| {
        var s: Scheduler = .{ .gpa = init.gpa, .queue_packet_count = queued, .hold_count = held };
        defer s.deinit();
        verified = try s.start() and verified;
        queued = s.queue_packet_count;
        held = s.hold_count;
    }

    var buf: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buf);
    const out = &stdout.interface;
    try out.print("{s}\npackets queued: {d}\ntasks held: {d}\n", .{ if (verified) "verified" else "wrong", queued, held });
    try out.flush();
}
