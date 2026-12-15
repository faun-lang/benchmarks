// Havlak: finds the loops of a small control flow graph 1500 times, then those
// of a graph of 5213 blocks N + 1 times.
// This repo's Zig, after Are We Fast Yet's benchmarks/C++/src/havlak.h
// (Apache-2.0, Google's loop recognition benchmark as AWFY adapted it), changed
// to take as its size how many times the large graph's loops are found again,
// where AWFY fixes that at 50 and varies the small graph's 1500, and to print
// what it found. AWFY's Vector, Set and IdentityDictionary are written out for
// the types used here.
// Each search found again numbers its loops on from the last one's.

const std = @import("std");
const Allocator = std.mem.Allocator;

// AWFY's Vector: an array that grows at its end and is taken from its front.
fn Vector(comptime T: type) type {
    return struct {
        const Self = @This();

        storage: []T = &.{},
        first: usize = 0,
        last: usize = 0,

        fn init(gpa: Allocator, capacity: usize) Allocator.Error!Self {
            return .{ .storage = try gpa.alloc(T, capacity) };
        }

        fn deinit(v: *Self, gpa: Allocator) void {
            gpa.free(v.storage);
        }

        fn append(v: *Self, gpa: Allocator, elem: T) Allocator.Error!void {
            if (v.storage.len == 0) {
                v.storage = try gpa.alloc(T, 10);
            } else if (v.last >= v.storage.len) {
                v.storage = try gpa.realloc(v.storage, v.storage.len * 2);
            }
            v.storage[v.last] = elem;
            v.last += 1;
        }

        fn size(v: *const Self) usize {
            return v.last - v.first;
        }

        fn isEmpty(v: *const Self) bool {
            return v.last == v.first;
        }

        fn at(v: *const Self, i: usize) T {
            return v.storage[v.first + i];
        }

        fn items(v: *const Self) []T {
            return v.storage[v.first..v.last];
        }

        fn removeFirst(v: *Self) ?T {
            if (v.isEmpty()) return null;
            v.first += 1;
            return v.storage[v.first - 1];
        }

        // Sets the element at `i`, growing the vector to hold it. The new
        // slots are null, so `T` is optional.
        fn atPut(v: *Self, gpa: Allocator, i: usize, val: T) Allocator.Error!void {
            if (v.storage.len == 0) {
                v.storage = try gpa.alloc(T, @max(i + 1, 10));
                @memset(v.storage, null);
            } else if (i >= v.last - v.first) {
                var new_length = v.storage.len;
                while (new_length <= i + v.first) new_length *= 2;
                const storage = try gpa.alloc(T, new_length);
                @memset(storage, null);
                @memcpy(storage[0..v.last], v.storage[0..v.last]);
                gpa.free(v.storage);
                v.storage = storage;
            }
            v.storage[v.first + i] = val;
            if (v.last < i + 1) v.last = i + 1;
        }

        fn has(v: *const Self, e: T) bool {
            for (v.items()) |item| {
                if (item == e) return true;
            }
            return false;
        }

        // AWFY's Set of objects: the vector searched before each addition.
        fn setAdd(v: *Self, gpa: Allocator, e: T) Allocator.Error!void {
            if (!v.has(e)) try v.append(gpa, e);
        }
    };
}

// AWFY's Set of numbers: a vector searched before each addition.
const IntSet = struct {
    items: std.ArrayList(i32) = .empty,

    fn add(s: *IntSet, gpa: Allocator, n: i32) Allocator.Error!void {
        for (s.items.items) |item| {
            if (item == n) return;
        }
        try s.items.append(gpa, n);
    }
};

const BasicBlock = struct {
    in_edges: Vector(*BasicBlock),
    out_edges: Vector(*BasicBlock),
    name: i32,
};

// AWFY's IdentityDictionary from blocks to numbers: chained buckets, hashed
// by the block's name, that double when they hold more entries than buckets.
const Dictionary = struct {
    const Entry = struct {
        hash: u32,
        key: *const BasicBlock,
        value: i32,
        next: ?*Entry,
    };

    buckets: []?*Entry,
    size: u32 = 0,

    fn init(gpa: Allocator) Allocator.Error!Dictionary {
        const buckets = try gpa.alloc(?*Entry, 16);
        @memset(buckets, null);
        return .{ .buckets = buckets };
    }

    fn hashOf(key: *const BasicBlock) u32 {
        const h: u32 = @bitCast(key.name);
        return h ^ (h >> 16);
    }

    fn at(d: *const Dictionary, key: *const BasicBlock) ?*i32 {
        const h = hashOf(key);
        var cursor = d.buckets[h & (d.buckets.len - 1)];
        while (cursor) |e| : (cursor = e.next) {
            if (e.hash == h and e.key == key) return &e.value;
        }
        return null;
    }

    fn resize(d: *Dictionary, gpa: Allocator) Allocator.Error!void {
        const old_capacity = d.buckets.len;
        const old = d.buckets;
        d.buckets = try gpa.alloc(?*Entry, old_capacity * 2);
        @memset(d.buckets, null);
        for (old, 0..) |bucket, i| {
            var lo_head: ?*Entry = null;
            var lo_tail: ?*Entry = null;
            var hi_head: ?*Entry = null;
            var hi_tail: ?*Entry = null;
            var cursor = bucket;
            while (cursor) |e| : (cursor = e.next) {
                if (e.hash & old_capacity == 0) {
                    if (lo_tail) |t| t.next = e else lo_head = e;
                    lo_tail = e;
                } else {
                    if (hi_tail) |t| t.next = e else hi_head = e;
                    hi_tail = e;
                }
            }
            if (lo_tail) |t| {
                t.next = null;
                d.buckets[i] = lo_head;
            }
            if (hi_tail) |t| {
                t.next = null;
                d.buckets[i + old_capacity] = hi_head;
            }
        }
        gpa.free(old);
    }

    fn atPut(d: *Dictionary, gpa: Allocator, key: *const BasicBlock, value: i32) Allocator.Error!void {
        const h = hashOf(key);
        var slot = &d.buckets[h & (d.buckets.len - 1)];
        while (slot.*) |e| {
            if (e.hash == h and e.key == key) {
                e.value = value;
                return;
            }
            slot = &e.next;
        }
        const e = try gpa.create(Entry);
        e.* = .{ .hash = h, .key = key, .value = value, .next = null };
        slot.* = e;
        d.size += 1;
        if (d.size > d.buckets.len) try d.resize(gpa);
    }

    fn deinit(d: *Dictionary, gpa: Allocator) void {
        for (d.buckets) |bucket| {
            var cursor = bucket;
            while (cursor) |e| {
                cursor = e.next;
                gpa.destroy(e);
            }
        }
        gpa.free(d.buckets);
    }
};

const ControlFlowGraph = struct {
    basic_block_map: Vector(?*BasicBlock) = .{},
    start_node: ?*BasicBlock = null,
    edge_count: i32 = 0,

    fn createNode(cfg: *ControlFlowGraph, gpa: Allocator, name: i32) Allocator.Error!*BasicBlock {
        const index: usize = @intCast(name);
        var node: *BasicBlock = undefined;
        if (index < cfg.basic_block_map.size() and cfg.basic_block_map.at(index) != null) {
            node = cfg.basic_block_map.at(index).?;
        } else {
            node = try gpa.create(BasicBlock);
            node.* = .{
                .in_edges = try .init(gpa, 2),
                .out_edges = try .init(gpa, 2),
                .name = name,
            };
            try cfg.basic_block_map.atPut(gpa, index, node);
        }
        if (cfg.basic_block_map.size() == 1) cfg.start_node = node;
        return node;
    }

    fn addEdge(cfg: *ControlFlowGraph, gpa: Allocator, from_name: i32, to_name: i32) Allocator.Error!void {
        const from = try cfg.createNode(gpa, from_name);
        const to = try cfg.createNode(gpa, to_name);
        try from.out_edges.append(gpa, to);
        try to.in_edges.append(gpa, from);
        cfg.edge_count += 1;
    }

    fn deinit(cfg: *ControlFlowGraph, gpa: Allocator) void {
        for (cfg.basic_block_map.items()) |bb| {
            const block = bb.?;
            block.in_edges.deinit(gpa);
            block.out_edges.deinit(gpa);
            gpa.destroy(block);
        }
        cfg.basic_block_map.deinit(gpa);
    }
};

const SimpleLoop = struct {
    basic_blocks: Vector(*BasicBlock),
    children: Vector(*SimpleLoop),
    parent: ?*SimpleLoop = null,
    header: ?*BasicBlock,
    is_reducible: bool,
    is_root: bool = false,
    nesting_level: i32 = 0,
    counter: i32 = 0,
    depth_level: i32 = 0,

    fn create(gpa: Allocator, bb: ?*BasicBlock, is_reducible: bool) Allocator.Error!*SimpleLoop {
        const loop = try gpa.create(SimpleLoop);
        loop.* = .{
            .basic_blocks = try .init(gpa, 10),
            .children = try .init(gpa, 10),
            .header = bb,
            .is_reducible = is_reducible,
        };
        if (bb) |b| try loop.basic_blocks.append(gpa, b);
        return loop;
    }

    fn setParent(loop: *SimpleLoop, gpa: Allocator, parent: *SimpleLoop) Allocator.Error!void {
        loop.parent = parent;
        try parent.children.setAdd(gpa, loop);
    }

    fn setNestingLevel(loop: *SimpleLoop, level: i32) void {
        loop.nesting_level = level;
        if (level == 0) loop.is_root = true;
    }

    fn calculateNestingLevelRec(loop: *SimpleLoop, depth: i32) void {
        loop.depth_level = depth;
        for (loop.children.items()) |child| {
            child.calculateNestingLevelRec(depth + 1);
            loop.setNestingLevel(@max(loop.nesting_level, 1 + child.nesting_level));
        }
    }
};

const LoopStructureGraph = struct {
    root: *SimpleLoop,
    loops: Vector(*SimpleLoop),
    loop_counter: i32,

    // The loops are numbered from loop_counter on.
    fn init(gpa: Allocator, loop_counter: i32) Allocator.Error!LoopStructureGraph {
        var lsg: LoopStructureGraph = .{
            .root = try SimpleLoop.create(gpa, null, true),
            .loops = try .init(gpa, 0),
            .loop_counter = loop_counter,
        };
        lsg.root.setNestingLevel(0);
        lsg.root.counter = lsg.loop_counter;
        lsg.loop_counter += 1;
        try lsg.loops.append(gpa, lsg.root);
        return lsg;
    }

    fn createNewLoop(lsg: *LoopStructureGraph, gpa: Allocator, bb: *BasicBlock, is_reducible: bool) Allocator.Error!*SimpleLoop {
        const loop = try SimpleLoop.create(gpa, bb, is_reducible);
        loop.counter = lsg.loop_counter;
        lsg.loop_counter += 1;
        try lsg.loops.append(gpa, loop);
        return loop;
    }

    fn calculateNestingLevel(lsg: *LoopStructureGraph, gpa: Allocator) Allocator.Error!void {
        for (lsg.loops.items()) |loop| {
            if (!loop.is_root and loop.parent == null) try loop.setParent(gpa, lsg.root);
        }
        lsg.root.calculateNestingLevelRec(0);
    }

    fn deinit(lsg: *LoopStructureGraph, gpa: Allocator) void {
        for (lsg.loops.items()) |loop| {
            loop.basic_blocks.deinit(gpa);
            loop.children.deinit(gpa);
            gpa.destroy(loop);
        }
        lsg.loops.deinit(gpa);
    }
};

const UnionFindNode = struct {
    parent: *UnionFindNode = undefined,
    bb: ?*BasicBlock = null,
    loop: ?*SimpleLoop = null,
    dfs_number: i32 = 0,

    fn initNode(node: *UnionFindNode, bb: *BasicBlock, dfs_number: i32) void {
        node.parent = node;
        node.bb = bb;
        node.dfs_number = dfs_number;
        node.loop = null;
    }

    // The node's set, with every node passed on the way made to point at it.
    fn findSet(start: *UnionFindNode, gpa: Allocator) Allocator.Error!*UnionFindNode {
        var node_list: Vector(*UnionFindNode) = try .init(gpa, 0);
        defer node_list.deinit(gpa);
        var node = start;
        while (node != node.parent) {
            if (node.parent != node.parent.parent) try node_list.append(gpa, node);
            node = node.parent;
        }
        for (node_list.items()) |iter| iter.parent = start.parent;
        return node;
    }
};

const BlockType = enum { top, nonheader, reducible, self, irreducible, dead, last };
const unvisited: i32 = std.math.maxInt(i32);
const max_non_back_preds = 32 * 1024;

const HavlakLoopFinder = struct {
    gpa: Allocator,
    cfg: *ControlFlowGraph,
    lsg: *LoopStructureGraph,
    non_back_preds: []IntSet,
    back_preds: []std.ArrayList(i32),
    number: Dictionary,
    header: []i32,
    block_type: []BlockType,
    last: []i32,
    nodes: []*UnionFindNode,

    fn isAncestor(f: *const HavlakLoopFinder, w: i32, v: i32) bool {
        return w <= v and v <= f.last[@intCast(w)];
    }

    fn doDfs(f: *HavlakLoopFinder, current_node: *BasicBlock, current: i32) Allocator.Error!i32 {
        f.nodes[@intCast(current)].initNode(current_node, current);
        try f.number.atPut(f.gpa, current_node, current);
        var last_id = current;
        for (current_node.out_edges.items()) |target| {
            if (f.number.at(target).?.* == unvisited) last_id = try f.doDfs(target, last_id + 1);
        }
        f.last[@intCast(current)] = last_id;
        return last_id;
    }

    fn initAllNodes(f: *HavlakLoopFinder) Allocator.Error!void {
        for (f.cfg.basic_block_map.items()) |bb| try f.number.atPut(f.gpa, bb.?, unvisited);
        _ = try f.doDfs(f.cfg.start_node.?, 0);
    }

    fn processEdges(f: *HavlakLoopFinder, node_w: *BasicBlock, w: i32) Allocator.Error!void {
        const wi: usize = @intCast(w);
        for (node_w.in_edges.items()) |node_v| {
            const v = f.number.at(node_v).?.*;
            if (v != unvisited) {
                if (f.isAncestor(w, v)) {
                    try f.back_preds[wi].append(f.gpa, v);
                } else {
                    try f.non_back_preds[wi].add(f.gpa, v);
                }
            }
        }
    }

    fn identifyEdges(f: *HavlakLoopFinder, size: usize) Allocator.Error!void {
        for (0..size) |w| {
            f.header[w] = 0;
            f.block_type[w] = .nonheader;
            if (f.nodes[w].bb) |node_w| {
                try f.processEdges(node_w, @intCast(w));
            } else {
                f.block_type[w] = .dead;
            }
        }
    }

    fn stepD(f: *HavlakLoopFinder, w: usize, node_pool: *Vector(*UnionFindNode)) Allocator.Error!void {
        for (f.back_preds[w].items) |v| {
            if (v != w) {
                try node_pool.append(f.gpa, try f.nodes[@intCast(v)].findSet(f.gpa));
            } else {
                f.block_type[w] = .self;
            }
        }
    }

    fn stepEProcessNonBackPreds(f: *HavlakLoopFinder, w: usize, node_pool: *Vector(*UnionFindNode), work_list: *Vector(*UnionFindNode), x: *UnionFindNode) Allocator.Error!void {
        const preds = &f.non_back_preds[@intCast(x.dfs_number)];
        // The set may grow while it is walked when x is w's own node, so it
        // is read by index, as the C does.
        var i: usize = 0;
        while (i < preds.items.items.len) : (i += 1) {
            const y = f.nodes[@intCast(preds.items.items[i])];
            const ydash = try y.findSet(f.gpa);
            if (!f.isAncestor(@intCast(w), ydash.dfs_number)) {
                f.block_type[w] = .irreducible;
                try f.non_back_preds[w].add(f.gpa, ydash.dfs_number);
            } else if (ydash.dfs_number != w and !node_pool.has(ydash)) {
                try work_list.append(f.gpa, ydash);
                try node_pool.append(f.gpa, ydash);
            }
        }
    }

    fn setLoopAttributes(f: *HavlakLoopFinder, w: usize, node_pool: *const Vector(*UnionFindNode), loop: *SimpleLoop) Allocator.Error!void {
        f.nodes[w].loop = loop;
        for (node_pool.items()) |node| {
            f.header[@intCast(node.dfs_number)] = @intCast(w);
            node.parent = f.nodes[w];
            if (node.loop) |child| {
                try child.setParent(f.gpa, loop);
            } else {
                try loop.basic_blocks.setAdd(f.gpa, node.bb.?);
            }
        }
    }
};

fn findLoops(gpa: Allocator, cfg: *ControlFlowGraph, lsg: *LoopStructureGraph) Allocator.Error!void {
    if (cfg.start_node == null) return;
    const size = cfg.basic_block_map.size();
    var f: HavlakLoopFinder = .{
        .gpa = gpa,
        .cfg = cfg,
        .lsg = lsg,
        .non_back_preds = try gpa.alloc(IntSet, size),
        .back_preds = try gpa.alloc(std.ArrayList(i32), size),
        .number = try .init(gpa),
        .header = try gpa.alloc(i32, size),
        .block_type = try gpa.alloc(BlockType, size),
        .last = try gpa.alloc(i32, size),
        .nodes = try gpa.alloc(*UnionFindNode, size),
    };
    @memset(f.non_back_preds, .{});
    @memset(f.back_preds, .empty);
    for (f.nodes) |*node| {
        node.* = try gpa.create(UnionFindNode);
        node.*.* = .{};
    }

    try f.initAllNodes();
    try f.identifyEdges(size);

    // The start node is the root of every other loop.
    f.header[0] = 0;
    var w = size;
    while (w > 0) {
        w -= 1;
        var node_pool: Vector(*UnionFindNode) = try .init(gpa, 0); // 'P' in Havlak's paper
        defer node_pool.deinit(gpa);
        const node_w = f.nodes[w].bb orelse continue;
        try f.stepD(w, &node_pool);
        var work_list: Vector(*UnionFindNode) = try .init(gpa, 0);
        defer work_list.deinit(gpa);
        for (node_pool.items()) |node| try work_list.append(gpa, node);
        if (node_pool.size() != 0) f.block_type[w] = .reducible;

        var gave_up = false;
        while (work_list.removeFirst()) |x| {
            if (f.non_back_preds[@intCast(x.dfs_number)].items.items.len > max_non_back_preds) {
                gave_up = true;
                break;
            }
            try f.stepEProcessNonBackPreds(w, &node_pool, &work_list, x);
        }
        if (gave_up) break;
        if (node_pool.size() > 0 or f.block_type[w] == .self) {
            const loop = try lsg.createNewLoop(gpa, node_w, f.block_type[w] != .irreducible);
            try f.setLoopAttributes(w, &node_pool, loop);
        }
    }

    for (0..size) |i| {
        f.non_back_preds[i].items.deinit(gpa);
        f.back_preds[i].deinit(gpa);
        gpa.destroy(f.nodes[i]);
    }
    gpa.free(f.non_back_preds);
    gpa.free(f.back_preds);
    gpa.free(f.header);
    gpa.free(f.block_type);
    gpa.free(f.last);
    gpa.free(f.nodes);
    f.number.deinit(gpa);
}

const Builder = struct {
    gpa: Allocator,
    cfg: *ControlFlowGraph,

    fn diamond(b: Builder, start: i32) Allocator.Error!i32 {
        const bb0 = start;
        try b.cfg.addEdge(b.gpa, bb0, bb0 + 1);
        try b.cfg.addEdge(b.gpa, bb0, bb0 + 2);
        try b.cfg.addEdge(b.gpa, bb0 + 1, bb0 + 3);
        try b.cfg.addEdge(b.gpa, bb0 + 2, bb0 + 3);
        return bb0 + 3;
    }

    fn connect(b: Builder, start: i32, end: i32) Allocator.Error!void {
        try b.cfg.addEdge(b.gpa, start, end);
    }

    fn straight(b: Builder, start: i32, n: i32) Allocator.Error!i32 {
        var i: i32 = 0;
        while (i < n) : (i += 1) try b.connect(start + i, start + i + 1);
        return start + n;
    }

    fn baseLoop(b: Builder, from: i32) Allocator.Error!i32 {
        const header = try b.straight(from, 1);
        const diamond1 = try b.diamond(header);
        const d11 = try b.straight(diamond1, 1);
        const diamond2 = try b.diamond(d11);
        var footer = try b.straight(diamond2, 1);
        try b.connect(diamond2, d11);
        try b.connect(diamond1, header);
        try b.connect(footer, from);
        footer = try b.straight(footer, 1);
        return footer;
    }

    fn constructSimpleCfg(b: Builder) Allocator.Error!void {
        _ = try b.cfg.createNode(b.gpa, 0);
        _ = try b.baseLoop(0);
        _ = try b.cfg.createNode(b.gpa, 1);
        try b.cfg.addEdge(b.gpa, 0, 2);
    }

    fn constructCfg(b: Builder, par_loops: i32, ppar_loops: i32, pppar_loops: i32) Allocator.Error!void {
        var n: i32 = 2;
        var parlooptrees: i32 = 0;
        while (parlooptrees < par_loops) : (parlooptrees += 1) {
            _ = try b.cfg.createNode(b.gpa, n + 1);
            try b.connect(2, n + 1);
            n += 1;
            var i: i32 = 0;
            while (i < ppar_loops) : (i += 1) {
                const top = n;
                n = try b.straight(n, 1);
                var j: i32 = 0;
                while (j < pppar_loops) : (j += 1) n = try b.baseLoop(n);
                const bottom = try b.straight(n, 1);
                try b.connect(n, top);
                n = bottom;
            }
            try b.connect(n, 1);
        }
    }
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const find_loop_iterations = try std.fmt.parseInt(i32, args.next() orelse return error.Usage, 10);
    const dummy_loops = 1500;

    var cfg: ControlFlowGraph = .{};
    defer cfg.deinit(gpa);
    var lsg: LoopStructureGraph = try .init(gpa, 0);
    defer lsg.deinit(gpa);
    _ = try cfg.createNode(gpa, 0);

    const builder: Builder = .{ .gpa = gpa, .cfg = &cfg };
    try builder.constructSimpleCfg();
    for (0..dummy_loops) |_| try findLoops(gpa, &cfg, &lsg);
    try builder.constructCfg(10, 10, 5);
    try findLoops(gpa, &cfg, &lsg);
    var found: i32 = 0;
    var i: i32 = 0;
    while (i < find_loop_iterations) : (i += 1) {
        var l: LoopStructureGraph = try .init(gpa, found);
        defer l.deinit(gpa);
        try findLoops(gpa, &cfg, &l);
        found = l.loop_counter;
    }
    try lsg.calculateNestingLevel(gpa);

    const loops = lsg.loops.size();
    const nodes = cfg.basic_block_map.size();
    const verified = loops == 6102 and nodes == 5213;
    var buffer: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &buffer);
    const out = &stdout.interface;
    try out.print("{s}\n", .{if (verified) "verified" else "wrong"});
    try out.print("loops: {d}\n", .{loops});
    try out.print("blocks: {d}\n", .{nodes});
    try out.print("deepest nesting: {d}\n", .{lsg.root.nesting_level});
    try out.print("loops found again: {d}\n", .{found});
    try out.flush();
}
