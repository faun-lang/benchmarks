// Quicksort: sort random numbers in place by recursive quicksort.
const std = @import("std");

// Hoare's partition around the middle number, then each part sorted.
fn quicksort(numbers: []u64) void {
    if (numbers.len < 2) return;
    const pivot = numbers[(numbers.len - 1) / 2];
    var i: usize = 0;
    var j = numbers.len - 1;
    while (true) {
        while (numbers[i] < pivot) i += 1;
        while (numbers[j] > pivot) j -= 1;
        if (i >= j) break;
        std.mem.swap(u64, &numbers[i], &numbers[j]);
        i += 1;
        j -= 1;
    }
    quicksort(numbers[0 .. j + 1]);
    quicksort(numbers[j + 1 ..]);
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    const numbers = try init.gpa.alloc(u64, n);
    defer init.gpa.free(numbers);
    var x: u64 = 0;
    for (numbers) |*number| {
        x = x *% 6364136223846793005 +% 1442695040888963407;
        number.* = x;
    }

    quicksort(numbers);
    var buffer: [128]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    if (!std.sort.isSorted(u64, numbers, {}, std.sort.asc(u64))) {
        try stdout.interface.print("not sorted\n", .{});
    } else {
        try stdout.interface.print("{} {} {}\n", .{ numbers[0], numbers[n / 2], numbers[n - 1] });
    }
    try stdout.interface.flush();
}
