// Support tickets: follow tickets, and turn down what shouldn't happen to one.

const std = @import("std");
const Allocator = std.mem.Allocator;

// Each state holds only what it needs: an open ticket has no owner.
const Ticket = union(enum) {
    open,
    assigned: []const u8,
    closed: []const u8,

    fn assign(ticket: Ticket, who: []const u8) error{AlreadyClosed}!Ticket {
        return switch (ticket) {
            .closed => error.AlreadyClosed,
            .open, .assigned => .{ .assigned = who },
        };
    }

    fn close(ticket: Ticket) error{ AlreadyClosed, NotAssigned }!Ticket {
        return switch (ticket) {
            .open => error.NotAssigned,
            .assigned => |who| .{ .closed = who },
            .closed => error.AlreadyClosed,
        };
    }

    fn owner(ticket: Ticket) ?[]const u8 {
        return switch (ticket) {
            .open => null,
            .assigned, .closed => |who| who,
        };
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var tickets: std.StringHashMap(Ticket) = .init(gpa);
    defer {
        var it = tickets.iterator();
        while (it.next()) |entry| {
            gpa.free(entry.key_ptr.*);
            if (entry.value_ptr.owner()) |who| gpa.free(who);
        }
        tickets.deinit();
    }
    var already_closed: u64 = 0;
    var not_assigned: u64 = 0;

    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    while (try stdin.interface.takeDelimiter('\n')) |event| {
        var words = std.mem.splitScalar(u8, event, ' ');
        const Kind = enum { assign, close };
        const kind = std.meta.stringToEnum(Kind, words.first()) orelse continue;
        const id = words.next() orelse continue;
        // A ticket is open until something happens to it.
        const ticket = tickets.get(id) orelse .open;
        const moved = switch (kind) {
            .assign => ticket.assign(words.next() orelse continue),
            .close => ticket.close(),
        } catch |err| {
            switch (err) {
                error.AlreadyClosed => already_closed += 1,
                error.NotAssigned => not_assigned += 1,
            }
            continue;
        };

        const entry = try tickets.getOrPut(id);
        if (!entry.found_existing) entry.key_ptr.* = try gpa.dupe(u8, id);
        // Closing keeps the owner's name, and assigning brings a new one.
        entry.value_ptr.* = switch (moved) {
            .assigned => |who| assigned: {
                if (ticket.owner()) |old| gpa.free(old);
                break :assigned .{ .assigned = try gpa.dupe(u8, who) };
            },
            .open, .closed => moved,
        };
    }

    var closed: usize = 0;
    var it = tickets.valueIterator();
    while (it.next()) |ticket| {
        if (ticket.* == .closed) closed += 1;
    }
    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("{d} assigned, {d} closed\n", .{ tickets.count() - closed, closed });
    try out.print("turned down: {d} already closed, {d} not assigned\n", .{ already_closed, not_assigned });
    try out.flush();
}
