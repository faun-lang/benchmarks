// Support tickets: follow tickets, and turn down what should not happen to one.
const std = @import("std");

const Ticket = union(enum) {
    open,
    assigned: []const u8,
    closed,

    fn assign(ticket: Ticket, who: []const u8) error{ AlreadyClosed, AlreadyAssigned }!Ticket {
        return switch (ticket) {
            .closed => error.AlreadyClosed,
            .assigned => |owner| if (std.mem.eql(u8, owner, who)) error.AlreadyAssigned else .{ .assigned = who },
            .open => .{ .assigned = who },
        };
    }

    fn close(ticket: Ticket) error{ AlreadyClosed, NotAssigned }!Ticket {
        return switch (ticket) {
            .open => error.NotAssigned,
            .assigned => .closed,
            .closed => error.AlreadyClosed,
        };
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    // The tickets' ids and owners are slices of the input, read whole.
    const input = try stdin.interface.allocRemaining(gpa, .unlimited);
    defer gpa.free(input);

    var tickets: std.StringHashMap(Ticket) = .init(gpa);
    defer tickets.deinit();
    var already_closed: usize = 0;
    var not_assigned: usize = 0;
    var already_assigned: usize = 0;
    var events = std.mem.tokenizeScalar(u8, input, '\n');
    while (events.next()) |event| {
        var words = std.mem.splitScalar(u8, event, ' ');
        const action = words.first();
        const id = words.next() orelse continue;
        // A ticket is open until something happens to it.
        const ticket = tickets.get(id) orelse .open;
        const next = if (std.mem.eql(u8, action, "assign"))
            ticket.assign(words.next() orelse continue)
        else if (std.mem.eql(u8, action, "close"))
            ticket.close()
        else
            continue;
        if (next) |moved| {
            try tickets.put(id, moved);
        } else |err| switch (err) {
            error.AlreadyClosed => already_closed += 1,
            error.NotAssigned => not_assigned += 1,
            error.AlreadyAssigned => already_assigned += 1,
        }
    }

    var closed: usize = 0;
    var it = tickets.valueIterator();
    while (it.next()) |ticket| {
        if (ticket.* == .closed) closed += 1;
    }
    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("{} assigned, {} closed\n", .{ tickets.count() - closed, closed });
    try out.print("turned down: {} already closed, {} not assigned, {} already assigned\n", .{ already_closed, not_assigned, already_assigned });
    try out.flush();
}
