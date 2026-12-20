// Save and load: change players at random, save them all as text, and load them back.
const std = @import("std");
const Allocator = std.mem.Allocator;

const item_names = [16][]const u8{
    "sword",  "shield", "bow",    "arrow", "potion",  "scroll", "ring", "amulet",
    "helmet", "boots",  "gloves", "cloak", "lantern", "rope",   "map",  "key",
};

// A player's name and items are slices of the text it was loaded from, or of
// `item_names`, so the text is kept until the players are saved.
const Player = struct {
    name: []const u8,
    level: i64 = 1,
    gold: i64 = 100,
    x: i64 = 0,
    y: i64 = 0,
    items: std.ArrayList([]const u8) = .empty,
};

const Random = struct {
    state: u64 = 0,

    fn next(r: *Random) u64 {
        r.state +%= 0x9e3779b97f4a7c15;
        var z = r.state;
        z = (z ^ (z >> 30)) *% 0xbf58476d1ce4e5b9;
        z = (z ^ (z >> 27)) *% 0x94d049bb133111eb;
        return z ^ (z >> 31);
    }

    fn below(r: *Random, n: usize) usize {
        return @intCast(r.next() % n);
    }

    fn signed(r: *Random, n: usize) i64 {
        return @intCast(r.below(n));
    }
};

fn change(gpa: Allocator, players: []Player, random: *Random) !void {
    const p = &players[random.below(players.len)];
    switch (random.below(5)) {
        0 => {
            p.x += random.signed(21) - 10;
            p.y += random.signed(21) - 10;
        },
        1 => p.gold += random.signed(1000) - 400,
        2 => try p.items.append(gpa, item_names[random.below(16)]),
        3 => if (p.items.items.len > 0) {
            _ = p.items.orderedRemove(0);
        },
        else => p.level += 1,
    }
}

fn save(gpa: Allocator, players: []const Player) ![]u8 {
    var text: std.ArrayList(u8) = .empty;
    for (players) |p| {
        try text.print(gpa, "{s} {} {} {} {} ", .{ p.name, p.level, p.gold, p.x, p.y });
        for (p.items.items, 0..) |item, i| {
            if (i > 0) try text.append(gpa, ',');
            try text.appendSlice(gpa, item);
        }
        try text.append(gpa, '\n');
    }
    return text.toOwnedSlice(gpa);
}

fn number(fields: *std.mem.SplitIterator(u8, .scalar)) !i64 {
    return std.fmt.parseInt(i64, fields.next() orelse return error.Malformed, 10);
}

fn load(gpa: Allocator, text: []const u8) ![]Player {
    var players: std.ArrayList(Player) = .empty;
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var fields = std.mem.splitScalar(u8, line, ' ');
        var player: Player = .{
            .name = fields.first(),
            .level = try number(&fields),
            .gold = try number(&fields),
            .x = try number(&fields),
            .y = try number(&fields),
        };
        const items = fields.next() orelse return error.Malformed;
        if (items.len > 0) {
            var names = std.mem.splitScalar(u8, items, ',');
            while (names.next()) |name| try player.items.append(gpa, name);
        }
        try players.append(gpa, player);
    }
    return players.toOwnedSlice(gpa);
}

fn freePlayers(gpa: Allocator, players: []Player) void {
    for (players) |*p| p.items.deinit(gpa);
    gpa.free(players);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const n = try std.fmt.parseInt(usize, args.next() orelse "1000", 10);

    var random: Random = .{};
    const names = try gpa.alloc(u8, n * 10);
    const first = try gpa.alloc(Player, n);
    var used: usize = 0;
    for (first) |*p| {
        const name = names[used..][0 .. 3 + random.below(8)];
        for (name) |*letter| letter.* = 'a' + @as(u8, @intCast(random.below(26)));
        used += name.len;
        p.* = .{ .name = name };
    }
    var text = try save(gpa, first);
    freePlayers(gpa, first);
    gpa.free(names);

    for (0..20) |_| {
        const players = try load(gpa, text);
        for (0..n) |_| try change(gpa, players, &random);
        const saved = try save(gpa, players);
        freePlayers(gpa, players);
        gpa.free(text);
        text = saved;
    }
    defer gpa.free(text);

    var hash: u64 = 14695981039346656037;
    for (text) |byte| hash = (hash ^ byte) *% 1099511628211;
    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("bytes {}\nhash {}\n", .{ text.len, hash });
    try stdout.interface.flush();
}
