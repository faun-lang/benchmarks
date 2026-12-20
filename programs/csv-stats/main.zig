// CSV stats: print the mean and standard deviation of each column of weather readings.
const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    // The names are kept in a copy of the header, as the reader's buffer moves on.
    const header = try gpa.dupe(u8, try stdin.interface.takeDelimiter('\n') orelse return error.NoHeader);
    defer gpa.free(header);
    var names: std.ArrayList([]const u8) = .empty;
    defer names.deinit(gpa);
    var titles = std.mem.splitScalar(u8, header, ',');
    _ = titles.next();
    _ = titles.next();
    while (titles.next()) |name| try names.append(gpa, name);

    const columns = try gpa.alloc(std.ArrayList(f64), names.items.len);
    @memset(columns, .empty);
    defer {
        for (columns) |*values| values.deinit(gpa);
        gpa.free(columns);
    }
    while (try stdin.interface.takeDelimiter('\n')) |line| {
        var fields = std.mem.splitScalar(u8, line, ',');
        _ = fields.next();
        _ = fields.next();
        for (columns) |*values| {
            const field = fields.next() orelse break;
            if (field.len == 0) continue;
            try values.append(gpa, try std.fmt.parseFloat(f64, field));
        }
    }

    var buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    for (names.items, columns) |name, values| {
        const count: f64 = @floatFromInt(values.items.len);
        var sum: f64 = 0;
        for (values.items) |value| sum += value;
        const mean = sum / count;
        var squares: f64 = 0;
        for (values.items) |value| squares += (value - mean) * (value - mean);
        try out.print("{s} mean {d:.3} sd {d:.3} of {d}\n", .{ name, mean, @sqrt(squares / count), values.items.len });
    }
    try out.flush();
}
