// Quicksort: sort numbers, and print the smallest, the middle and the largest.

const std = @import("std");

fn sort(comptime T: type, items: []T) void {
    if (items.len < 2) return;
    var middle: usize = 0;
    for (1..items.len) |i| {
        if (items[i] < items[0]) {
            middle += 1;
            std.mem.swap(T, &items[i], &items[middle]);
        }
    }
    std.mem.swap(T, &items[0], &items[middle]);
    sort(T, items[0..middle]);
    sort(T, items[middle + 1 ..]);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    var numbers: std.ArrayList(u64) = .empty;
    defer numbers.deinit(gpa);
    while (try stdin.interface.takeDelimiter('\n')) |line| {
        try numbers.append(gpa, try std.fmt.parseInt(u64, line, 10));
    }
    sort(u64, numbers.items);

    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const items = numbers.items;
    for ([_]usize{ 0, items.len / 2, items.len - 1 }) |at| {
        try stdout.interface.print("{d}\n", .{items[at]});
    }
    try stdout.interface.flush();
}
