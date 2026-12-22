// LZ77: compress generated log text, finding matches through a hash table, decompress it, and check the round trip.
const std = @import("std");

const phrase = "GET /api/v2/frame?engine=bitters&pass=deferred&page=";

fn nextRandom(state: *u64) u64 {
    state.* +%= 0x9e3779b97f4a7c15;
    var z = state.*;
    z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
    z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
    return z ^ (z >> 31);
}

// Lines of the phrase and a digit, and now and then eight bytes of noise.
fn generate(gpa: std.mem.Allocator, length: usize) !std.ArrayList(u8) {
    var text: std.ArrayList(u8) = try .initCapacity(gpa, length + 64);
    var state: u64 = 0;
    while (text.items.len < length) {
        const r = nextRandom(&state);
        if (r % 4 != 0) {
            text.appendSliceAssumeCapacity(phrase);
            text.appendSliceAssumeCapacity(&.{ '0' + @as(u8, @intCast(r / 4 % 10)), '\n' });
        } else {
            text.appendSliceAssumeCapacity(&std.mem.toBytes(std.mem.nativeToLittle(u64, r)));
        }
    }
    text.shrinkRetainingCapacity(length);
    return text;
}

fn hash(bytes: []const u8) usize {
    const word = std.mem.readInt(u32, bytes[0..4], .little);
    return (word *% 2654435761) >> 16;
}

// Runs of up to 128 literal bytes, each after its length less one.
fn putLiterals(out: *std.ArrayList(u8), literals: []const u8) void {
    var rest = literals;
    while (rest.len > 0) {
        const run = @min(rest.len, 128);
        out.appendAssumeCapacity(@intCast(run - 1));
        out.appendSliceAssumeCapacity(rest[0..run]);
        rest = rest[run..];
    }
}

// A match is 128 plus its length less 4, then its distance back, low byte first.
fn compress(gpa: std.mem.Allocator, text: []const u8) !std.ArrayList(u8) {
    var out: std.ArrayList(u8) = try .initCapacity(gpa, text.len + text.len / 128 + 1);
    const last = try gpa.alloc(u32, 65536);
    defer gpa.free(last);
    @memset(last, 0);
    var start: usize = 0;
    var at: usize = 0;
    while (at + 4 <= text.len) {
        const h = hash(text[at..]);
        const candidate: usize = last[h];
        last[h] = @intCast(at);
        const distance = at - candidate;
        var length: usize = 0;
        if (distance > 0 and distance < 65536) {
            while (length < 131 and at + length < text.len and text[candidate + length] == text[at + length]) length += 1;
        }
        if (length < 4) {
            at += 1;
            continue;
        }
        putLiterals(&out, text[start..at]);
        out.appendSliceAssumeCapacity(&.{ @intCast(128 + length - 4), @truncate(distance), @intCast(distance >> 8) });
        at += length;
        start = at;
    }
    putLiterals(&out, text[start..]);
    return out;
}

// `length` is the text's.
fn decompress(gpa: std.mem.Allocator, in: []const u8, length: usize) !std.ArrayList(u8) {
    var out: std.ArrayList(u8) = try .initCapacity(gpa, length);
    var at: usize = 0;
    while (at < in.len) {
        const tag: usize = in[at];
        if (tag < 128) {
            out.appendSliceAssumeCapacity(in[at + 1 .. at + tag + 2]);
            at += tag + 2;
        } else {
            const distance = @as(usize, in[at + 1]) | @as(usize, in[at + 2]) << 8;
            // Byte by byte, since a match may overlap what it copies.
            for (0..tag - 128 + 4) |_| out.appendAssumeCapacity(out.items[out.items.len - distance]);
            at += 3;
        }
    }
    return out;
}

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const mib = try std.fmt.parseInt(usize, args.next() orelse "1", 10);

    var text = try generate(init.gpa, mib << 20);
    defer text.deinit(init.gpa);
    var compressed = try compress(init.gpa, text.items);
    defer compressed.deinit(init.gpa);
    var restored = try decompress(init.gpa, compressed.items, text.items.len);
    defer restored.deinit(init.gpa);
    if (!std.mem.eql(u8, text.items, restored.items)) @panic("the round trip changed the text");

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{}\n", .{compressed.items.len});
    try stdout.interface.flush();
}
