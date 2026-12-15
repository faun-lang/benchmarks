// Rbtree-ck: insert n keys into a persistent red-black tree, keeping every fifth
// version, then count the values that are true in the last.
// Zig after Koka's test/bench/koka/rbtree-ck.kk (Apache-2.0), by way of this
// repo's C: each insert copies the path it walks and shares the rest, and every
// node counts the trees holding it, so a version that is not kept is freed.

const std = @import("std");
const Allocator = std.mem.Allocator;

const Color = enum { red, black };

// The empty tree is null.
const Tree = struct {
    rc: usize,
    color: Color,
    left: ?*Tree,
    key: i64,
    value: bool,
    right: ?*Tree,
};

const Trees = struct {
    gpa: Allocator,

    fn share(_: Trees, t: ?*Tree) ?*Tree {
        if (t) |n| n.rc += 1;
        return t;
    }

    fn drop(trees: Trees, t: ?*Tree) void {
        const n = t orelse return;
        n.rc -= 1;
        if (n.rc == 0) {
            trees.drop(n.left);
            trees.drop(n.right);
            trees.gpa.destroy(n);
        }
    }

    // A new node, which takes over the references `l` and `r`.
    fn make(trees: Trees, c: Color, l: ?*Tree, k: i64, v: bool, r: ?*Tree) !*Tree {
        const t = try trees.gpa.create(Tree);
        t.* = .{ .rc = 1, .color = c, .left = l, .key = k, .value = v, .right = r };
        return t;
    }

    // `s` is the new left subtree of a black node `kv`, `vv` whose right is
    // `t`. Both references are taken over.
    fn balance1(trees: Trees, kv: i64, vv: bool, t: ?*Tree, s: ?*Tree) !?*Tree {
        const n = s orelse {
            trees.drop(t);
            return null;
        };
        defer trees.drop(n);
        if (isRed(n.left)) {
            const l = n.left.?;
            return try trees.make(.red, try trees.make(.black, trees.share(l.left), l.key, l.value, trees.share(l.right)), n.key, n.value, try trees.make(.black, trees.share(n.right), kv, vv, t));
        } else if (isRed(n.right)) {
            const r = n.right.?;
            return try trees.make(.red, try trees.make(.black, trees.share(n.left), n.key, n.value, trees.share(r.left)), r.key, r.value, try trees.make(.black, trees.share(r.right), kv, vv, t));
        }
        return try trees.make(.black, try trees.make(.red, trees.share(n.left), n.key, n.value, trees.share(n.right)), kv, vv, t);
    }

    // `s` is the new right subtree of a black node `kv`, `vv` whose left is `t`.
    fn balance2(trees: Trees, t: ?*Tree, kv: i64, vv: bool, s: ?*Tree) !?*Tree {
        const n = s orelse {
            trees.drop(t);
            return null;
        };
        defer trees.drop(n);
        if (isRed(n.left)) {
            const l = n.left.?;
            return try trees.make(.red, try trees.make(.black, t, kv, vv, trees.share(l.left)), l.key, l.value, try trees.make(.black, trees.share(l.right), n.key, n.value, trees.share(n.right)));
        } else if (isRed(n.right)) {
            const r = n.right.?;
            return try trees.make(.red, try trees.make(.black, t, kv, vv, trees.share(n.left)), n.key, n.value, try trees.make(.black, trees.share(r.left), r.key, r.value, trees.share(r.right)));
        }
        return try trees.make(.black, t, kv, vv, try trees.make(.red, trees.share(n.left), n.key, n.value, trees.share(n.right)));
    }

    // A new tree with `kx` set to `vx`; `t` is left as it was.
    fn ins(trees: Trees, t: ?*Tree, kx: i64, vx: bool) Allocator.Error!?*Tree {
        const n = t orelse return try trees.make(.red, null, kx, vx, null);
        const l = n.left;
        const r = n.right;
        const ky = n.key;
        const vy = n.value;
        if (n.color == .red) {
            if (kx < ky) return try trees.make(.red, try trees.ins(l, kx, vx), ky, vy, trees.share(r));
            if (kx == ky) return try trees.make(.red, trees.share(l), kx, vx, trees.share(r));
            return try trees.make(.red, trees.share(l), ky, vy, try trees.ins(r, kx, vx));
        }
        if (kx < ky) {
            if (isRed(l)) return trees.balance1(ky, vy, trees.share(r), try trees.ins(l, kx, vx));
            return try trees.make(.black, try trees.ins(l, kx, vx), ky, vy, trees.share(r));
        }
        if (kx == ky) return try trees.make(.black, trees.share(l), kx, vx, trees.share(r));
        if (isRed(r)) return trees.balance2(trees.share(l), ky, vy, try trees.ins(r, kx, vx));
        return try trees.make(.black, trees.share(l), ky, vy, try trees.ins(r, kx, vx));
    }

    fn insert(trees: Trees, t: ?*Tree, k: i64, v: bool) !?*Tree {
        const u = try trees.ins(t, k, v);
        // `u` is new and held by no one else, so it can be blackened where it is.
        if (isRed(t)) u.?.color = .black;
        return u;
    }
};

fn isRed(t: ?*const Tree) bool {
    return if (t) |n| n.color == .red else false;
}

fn countTrue(t: ?*const Tree, acc: i64) i64 {
    const n = t orelse return acc;
    return countTrue(n.right, countTrue(n.left, acc) + @intFromBool(n.value));
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const size = try std.fmt.parseInt(i64, args.next() orelse return error.Usage, 10);

    const trees: Trees = .{ .gpa = gpa };
    var kept: std.ArrayList(?*Tree) = .empty;
    defer {
        for (kept.items) |t| trees.drop(t);
        kept.deinit(gpa);
    }
    var t: ?*Tree = null;
    var n = size;
    while (n > 0) : (n -= 1) {
        const u = try trees.insert(t, n, @rem(n, 10) == 0);
        trees.drop(t);
        t = u;
        if (@rem(n, 5) == 0) try kept.append(gpa, trees.share(t));
    }
    try kept.append(gpa, t);

    var buffer: [64]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    try stdout.interface.print("{d}\n", .{countTrue(t, 0)});
    try stdout.interface.flush();
}
