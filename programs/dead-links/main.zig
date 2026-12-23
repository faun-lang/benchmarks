// Dead links: follow every address of a site through its redirects, to a page or to nothing.
const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    const text = try stdin.interface.allocRemaining(gpa, .unlimited);
    defer gpa.free(text);

    // Each address is a slice of the text, so none is copied.
    var site: std.StringHashMap([]const u8) = .init(gpa);
    defer site.deinit();
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        const space = std.mem.indexOfScalar(u8, line, ' ') orelse continue;
        try site.put(line[0..space], line[space + 1 ..]);
    }

    var pages: u64 = 0;
    var dead: u64 = 0;
    var redirects: u64 = 0;
    var longest: u64 = 0;
    var targets = site.valueIterator();
    while (targets.next()) |first| {
        var followed: u64 = 0;
        var at: ?[]const u8 = first.*;
        while (at) |target| {
            if (std.mem.eql(u8, target, "-")) break;
            followed += 1;
            at = site.get(target);
        }
        if (at == null) dead += 1 else pages += 1;
        redirects += followed;
        longest = @max(longest, followed);
    }

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("addresses {}\npages reached {}\ndead {}\n", .{ site.count(), pages, dead });
    try out.print("redirects followed {}\nlongest {}\n", .{ redirects, longest });
    try out.flush();
}
