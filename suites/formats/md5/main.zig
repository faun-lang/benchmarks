// MD5: hash standard input a piece at a time, and print the digest in hex.

const std = @import("std");

pub fn main(init: std.process.Init) !void {
    var buffer: [65536]u8 = undefined;
    var stdin = std.Io.File.stdin().readerStreaming(init.io, &.{});
    var hash: std.crypto.hash.Md5 = .init(.{});
    while (true) {
        const n = try stdin.interface.readSliceShort(&buffer);
        if (n == 0) break;
        hash.update(buffer[0..n]);
    }
    var digest: [std.crypto.hash.Md5.digest_length]u8 = undefined;
    hash.final(&digest);

    var out_buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &out_buffer);
    try stdout.interface.print("{x}\n", .{&digest});
    try stdout.interface.flush();
}
