// Access log: find the pages that a web server sent the most for.

const std = @import("std");

const Request = struct {
    path: []const u8,
    status: u16,
    bytes: u64,

    // A line such as `203.0.113.7 - - [06/Dec/2026:10:15:32 +0000] "GET / HTTP/1.1" 200 512`.
    fn parse(line: []const u8) ?Request {
        var parts = std.mem.splitScalar(u8, line, '"');
        _ = parts.first();
        const request = parts.next() orelse return null;
        const result = parts.next() orelse return null;
        if (parts.next() != null) return null;

        var words = std.mem.splitScalar(u8, request, ' ');
        _ = words.first();
        const path = words.next() orelse return null;
        _ = words.next() orelse return null;
        if (words.next() != null) return null;

        const trimmed = std.mem.trim(u8, result, &std.ascii.whitespace);
        const space = std.mem.indexOfScalar(u8, trimmed, ' ') orelse return null;
        const bytes = trimmed[space + 1 ..];
        return .{
            .path = path,
            .status = std.fmt.parseInt(u16, trimmed[0..space], 10) catch return null,
            .bytes = if (std.mem.eql(u8, bytes, "-")) 0 else std.fmt.parseInt(u64, bytes, 10) catch return null,
        };
    }
};

const Page = struct {
    requests: u64 = 0,
    bytes: u64 = 0,
};

const Entry = struct {
    path: []const u8,
    page: Page,

    // Most sent first, and by path where as much.
    fn lessThan(_: void, a: Entry, b: Entry) bool {
        if (a.page.bytes != b.page.bytes) return a.page.bytes > b.page.bytes;
        return std.mem.lessThan(u8, a.path, b.path);
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var pages: std.StringHashMap(Page) = .init(gpa);
    defer {
        var keys = pages.keyIterator();
        while (keys.next()) |path| gpa.free(path.*);
        pages.deinit();
    }
    var errors: u64 = 0;
    var unreadable: u64 = 0;

    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    while (try stdin.interface.takeDelimiter('\n')) |line| {
        const request = Request.parse(line) orelse {
            unreadable += 1;
            continue;
        };
        if (request.status >= 500) errors += 1;
        const page = try pages.getOrPut(request.path);
        if (!page.found_existing) {
            page.key_ptr.* = try gpa.dupe(u8, request.path);
            page.value_ptr.* = .{};
        }
        page.value_ptr.requests += 1;
        page.value_ptr.bytes += request.bytes;
    }

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("{d} pages, {d} errors, {d} unreadable lines\n", .{ pages.count(), errors, unreadable });

    var busiest: std.ArrayList(Entry) = .empty;
    defer busiest.deinit(gpa);
    var it = pages.iterator();
    while (it.next()) |entry| try busiest.append(gpa, .{ .path = entry.key_ptr.*, .page = entry.value_ptr.* });
    std.mem.sortUnstable(Entry, busiest.items, {}, Entry.lessThan);
    for (busiest.items[0..@min(10, busiest.items.len)]) |entry| {
        try out.print("{d}\t{d}\t{s}\n", .{ entry.page.bytes, entry.page.requests, entry.path });
    }
    try out.flush();
}
