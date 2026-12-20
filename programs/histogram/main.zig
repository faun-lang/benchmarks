// Histogram: equalise the brightness of colour frames through a histogram of it.
const std = @import("std");

const size = 512;
const pixels = size * size;

const Pixel = struct { red: u8, green: u8, blue: u8 };

const SplitMix64 = struct {
    state: u64,

    fn next(s: *SplitMix64) u64 {
        s.state +%= 0x9e3779b97f4a7c15;
        var z = s.state;
        z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
        z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
        return z ^ (z >> 31);
    }
};

fn luma(p: Pixel) f64 {
    const red: f64 = @floatFromInt(p.red);
    const green: f64 = @floatFromInt(p.green);
    const blue: f64 = @floatFromInt(p.blue);
    return 0.299 * red + 0.587 * green + 0.114 * blue;
}

// The value clamped to 0 to 255 and truncated.
fn toByte(value: f64) usize {
    return @intFromFloat(std.math.clamp(value, 0, 255));
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const frames = try std.fmt.parseInt(usize, args.next() orelse "10", 10);

    var random: SplitMix64 = .{ .state = 42 };
    const image = try gpa.alloc(Pixel, pixels);
    defer gpa.free(image);
    var red: usize = 0;
    var green: usize = 0;
    var blue: usize = 0;
    for (0..frames) |_| {
        for (0..size) |y| {
            for (0..size) |x| {
                const noise = random.next();
                image[y * size + x] = .{
                    .red = @intCast(x * 192 / size + (noise & 63)),
                    .green = @intCast(y * 192 / size + (noise >> 8 & 63)),
                    .blue = @intCast((x + y) * 96 / size + (noise >> 16 & 63)),
                };
            }
        }

        var cdf: [256]usize = @splat(0);
        for (image) |p| cdf[toByte(luma(p))] += 1;
        for (1..256) |level| cdf[level] += cdf[level - 1];

        for (image) |p| {
            const y = luma(p);
            const cr = (@as(f64, @floatFromInt(p.red)) - y) * 0.713 + 128;
            const cb = (@as(f64, @floatFromInt(p.blue)) - y) * 0.564 + 128;
            const equalised = @as(f64, @floatFromInt(cdf[toByte(y)])) * (255.0 / @as(f64, pixels));
            red += toByte(equalised + (cr - 128) * 1.4);
            green += toByte(equalised - 0.343 * (cb - 128) - 0.711 * (cr - 128));
            blue += toByte(equalised + 1.765 * (cb - 128));
        }
    }

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{} {} {}\n", .{ red, green, blue });
    try stdout.interface.flush();
}
