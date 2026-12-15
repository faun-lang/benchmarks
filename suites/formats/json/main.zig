// JSON: parse a document from standard input, and count what it holds.

const std = @import("std");

// How many values, the sum of the integers, and the bytes of the strings,
// member names included.
const Tally = struct {
    values: i64 = 0,
    ints: i64 = 0,
    strings: i64 = 0,

    fn add(tally: *Tally, value: std.json.Value) void {
        tally.values += 1;
        switch (value) {
            .integer => |n| tally.ints += n,
            .string => |s| tally.strings += @intCast(s.len),
            .array => |array| for (array.items) |element| tally.add(element),
            .object => |object| {
                var members = object.iterator();
                while (members.next()) |member| {
                    tally.strings += @intCast(member.key_ptr.len);
                    tally.add(member.value_ptr.*);
                }
            },
            .null, .bool, .float, .number_string => {},
        }
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var in_buffer: [65536]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    const text = try stdin.interface.allocRemaining(gpa, .unlimited);
    defer gpa.free(text);

    const document = try std.json.parseFromSlice(std.json.Value, gpa, text, .{});
    defer document.deinit();
    var tally: Tally = .{};
    tally.add(document.value);

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("values {d} ints {d} strings {d}\n", .{ tally.values, tally.ints, tally.strings });
    try stdout.interface.flush();
}
