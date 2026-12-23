// Concordance: list the words of a text in alphabetical order, each with the lines it is on.
const std = @import("std");

fn order(a: []const u8, b: []const u8) std.math.Order {
    return std.mem.order(u8, a, b);
}

const Treap = std.Treap([]const u8, order);

// The treap links nodes and holds no values, so each entry has its node in it.
const Entry = struct {
    node: Treap.Node = undefined,
    lines: std.ArrayList(usize) = .empty,

    fn of(node: *Treap.Node) *Entry {
        return @fieldParentPtr("node", node);
    }
};

// Adds the line to the word's, unless it is the last of them already.
fn add(gpa: std.mem.Allocator, index: *Treap, word: []const u8, line: usize) !void {
    var slot = index.getEntryFor(word);
    if (slot.node) |node| {
        const lines = &Entry.of(node).lines;
        if (lines.getLast() != line) try lines.append(gpa, line);
    } else {
        const entry = try gpa.create(Entry);
        entry.* = .{};
        try entry.lines.append(gpa, line);
        slot.key = try gpa.dupe(u8, word);
        slot.set(&entry.node);
    }
}

// The first node whose word is not before `word`.
fn firstFrom(index: *const Treap, word: []const u8) ?*Treap.Node {
    var first: ?*Treap.Node = null;
    var at = index.root;
    while (at) |node| {
        if (std.mem.lessThan(u8, node.key, word)) {
            at = node.children[1];
        } else {
            first = node;
            at = node.children[0];
        }
    }
    return first;
}

fn destroy(gpa: std.mem.Allocator, tree: ?*Treap.Node) void {
    const node = tree orelse return;
    destroy(gpa, node.children[0]);
    destroy(gpa, node.children[1]);
    const entry = Entry.of(node);
    gpa.free(node.key);
    entry.lines.deinit(gpa);
    gpa.destroy(entry);
}

// A word is a run of letters, and any character past ASCII is one.
fn inWord(c: u8) bool {
    return std.ascii.isAlphabetic(c) or c >= 0x80;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var index: Treap = .{};
    defer destroy(gpa, index.root);

    var in_buffer: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buffer);
    var line: usize = 1;
    while (try stdin.interface.takeDelimiter('\n')) |text| : (line += 1) {
        for (text) |*c| c.* = std.ascii.toLower(c.*);
        var i: usize = 0;
        while (i < text.len) {
            while (i < text.len and !inWord(text[i])) i += 1;
            const start = i;
            while (i < text.len and inWord(text[i])) i += 1;
            if (i > start) try add(gpa, &index, text[start..i], line);
        }
    }

    var out_buffer: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &out_buffer);
    const out = &stdout.interface;
    var words = index.inorderIterator();
    while (words.next()) |node| {
        try out.writeAll(node.key);
        for (Entry.of(node).lines.items) |number| try out.print(" {}", .{number});
        try out.writeByte('\n');
    }

    var most: usize = 0;
    var start: [2]u8 = undefined;
    for ('a'..'z' + 1) |a| {
        for ('a'..'z' + 1) |b| {
            const low = [_]u8{ @intCast(a), @intCast(b) };
            const high = [_]u8{ @intCast(a), @intCast(b + 1) };
            var count: usize = 0;
            var at = firstFrom(&index, &low);
            while (at) |node| : (at = node.next()) {
                if (!std.mem.lessThan(u8, node.key, &high)) break;
                count += 1;
            }
            if (count > most) {
                most = count;
                start = low;
            }
        }
    }
    try out.print("most start with {s}: {}\n", .{ &start, most });
    try out.flush();
}
