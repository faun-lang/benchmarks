// Havlak: finds the loops of a small control flow graph 1500 times, then those
// of a graph of 5213 blocks N + 1 times.
// A Goose translation of Are We Fast Yet's benchmarks/C++/src/havlak.h
// (Apache-2.0, Google's loop recognition benchmark as AWFY adapted it), changed
// to take as its size how many times the large graph's loops are found again,
// where AWFY fixes that at 50 and varies the small graph's 1500, and to print
// what it found. Blocks, loops and union-find nodes live in arrays and name
// each other by index, since the depth-first search recurses and Goose keeps
// no reference stored inside a recursion. Each block's edges and each loop's
// blocks and children are sets searched before each addition, held as runs of
// a pool of numbers that grow as AWFY's Vector does, and AWFY's
// IdentityDictionary is written out for blocks.
// Each search found again numbers its loops on from the last one's.
import std;
import os;

let UNVISITED = 2147483647;
let MAXNONBACKPREDS = 32 * 1024;
// No block, loop or entry, where one is named by index.
let NONE = -1;

// A list of numbers: the first `count` of `capacity` numbers of a pool from
// `start` on. A full list moves to the pool's end with twice the room, as
// AWFY's Vector grows, unless it is already there.
struct List { start: i64, count: i64, capacity: i64 }

fn list(pool: i64[>..]&) -> List {
    let start = pool.len;
    pool.push(0);
    pool.push(0);
    return List { start: start, count: 0, capacity: 2 };
}

fn at(pool: i64[>..]&, l: List, i: i64) -> i64 { pool[l.start + i] }

fn list_push(pool: i64[>..]&, l: List&, x: i64) {
    if l.count == l.capacity {
        if l.start + l.capacity != pool.len {
            let start = pool.len;
            for i in l.count { pool.push(pool[l.start + i]); }
            l.start = start;
        }
        for i in l.capacity { pool.push(0); }
        l.capacity *= 2;
    }
    pool[l.start + l.count] = x;
    l.count += 1;
}

fn has(pool: i64[>..]&, l: List, x: i64) -> bool {
    for i in l.count { if pool[l.start + i] == x { return true; } }
    return false;
}

fn set_add(pool: i64[>..]&, l: List&, x: i64) {
    if !has(pool, l, x) { list_push(pool, l, x); }
}

struct BasicBlock { in_edges: List, out_edges: List }

struct ControlFlowGraph {
    blocks: BasicBlock[>..]&,
    edges: i64[>..]&,
    start_node: i64,
    edge_count: i64,
}

fn create_node(cfg: ControlFlowGraph&, name: i64) -> i64 {
    while cfg.blocks.len <= name {
        cfg.blocks.push(BasicBlock { in_edges: list(cfg.edges), out_edges: list(cfg.edges) });
    }
    if cfg.blocks.len == 1 { cfg.start_node = name; }
    return name;
}

fn add_edge(cfg: ControlFlowGraph&, from_name: i64, to_name: i64) {
    let from = create_node(cfg, from_name);
    let to = create_node(cfg, to_name);
    list_push(cfg.edges, cfg.blocks[from].out_edges, to);
    list_push(cfg.edges, cfg.blocks[to].in_edges, from);
    cfg.edge_count += 1;
}

// AWFY's IdentityDictionary from blocks to numbers: chained buckets, hashed by
// the block's name, that double when they hold more entries than buckets. Each
// bucket's entries are chained by index, from its head.
struct Entry { hash: i64, key: i64, value: i64, next: i64 }

struct Dictionary { heads: i64[>..]&, entries: Entry[>..]&, size: i64 }

fn identity_hash(key: i64) -> i64 {
    let h = key & 0xffffffff;
    return h ^ (h >> 16);
}

fn dictionary_at(d: Dictionary&, key: i64) -> i64 {
    let h = identity_hash(key);
    var e = d.heads[h & (d.heads.len - 1)];
    while e != NONE {
        let entry = d.entries[e];
        if entry.hash == h && entry.key == key { return entry.value; }
        e = entry.next;
    }
    return NONE;
}

fn dictionary_at_put(d: Dictionary&, key: i64, value: i64) {
    let h = identity_hash(key);
    let bucket = h & (d.heads.len - 1);
    var e = d.heads[bucket];
    var tail = NONE;
    while e != NONE {
        let entry .= d.entries[e];
        if entry.hash == h && entry.key == key {
            entry.value = value;
            return;
        }
        tail = e;
        e = entry.next;
    }
    d.entries.push(Entry { hash: h, key: key, value: value, next: NONE });
    let added = d.entries.len - 1;
    if tail == NONE { d.heads[bucket] = added; } else { d.entries[tail].next = added; }
    d.size += 1;
    if d.size > d.heads.len { dictionary_resize(d); }
}

// Splits each bucket's chain in two, keeping its order, as AWFY's does.
fn dictionary_resize(d: Dictionary&) {
    let old_capacity = d.heads.len;
    for i in old_capacity { d.heads.push(NONE); }
    for i in old_capacity {
        var low = NONE;
        var low_tail = NONE;
        var high = NONE;
        var high_tail = NONE;
        var e = d.heads[i];
        while e != NONE {
            let next = d.entries[e].next;
            d.entries[e].next = NONE;
            if d.entries[e].hash & old_capacity == 0 {
                if low_tail == NONE { low = e; } else { d.entries[low_tail].next = e; }
                low_tail = e;
            } else {
                if high_tail == NONE { high = e; } else { d.entries[high_tail].next = e; }
                high_tail = e;
            }
            e = next;
        }
        d.heads[i] = low;
        d.heads[i + old_capacity] = high;
    }
}

struct SimpleLoop {
    basic_blocks: List,
    children: List,
    parent: i64,
    header: i64,
    is_reducible: bool,
    is_root: bool,
    nesting_level: i64,
    counter: i64,
    depth_level: i64,
}

struct LoopStructureGraph {
    loops: SimpleLoop[>..]&,
    runs: i64[>..]&,
    loop_counter: i64,
}

let ROOT = 0;

// The loops are numbered from loop_counter on.
fn loop_structure_graph(loops: SimpleLoop[>..]&, runs: i64[>..]&, loop_counter: i64) -> LoopStructureGraph {
    var lsg = LoopStructureGraph { loops: loops, runs: runs, loop_counter: loop_counter };
    create_new_loop(lsg, NONE, true);
    set_nesting_level(lsg, ROOT, 0);
    return lsg;
}

fn create_new_loop(lsg: LoopStructureGraph&, bb: i64, is_reducible: bool) -> i64 {
    var basic_blocks = list(lsg.runs);
    if bb != NONE { list_push(lsg.runs, basic_blocks, bb); }
    lsg.loops.push(SimpleLoop {
        basic_blocks: basic_blocks, children: list(lsg.runs), parent: NONE, header: bb,
        is_reducible: is_reducible, is_root: false, nesting_level: 0,
        counter: lsg.loop_counter, depth_level: 0,
    });
    lsg.loop_counter += 1;
    return lsg.loops.len - 1;
}

fn set_parent(lsg: LoopStructureGraph&, l: i64, parent: i64) {
    lsg.loops[l].parent = parent;
    set_add(lsg.runs, lsg.loops[parent].children, l);
}

fn set_nesting_level(lsg: LoopStructureGraph&, l: i64, level: i64) {
    lsg.loops[l].nesting_level = level;
    if level == 0 { lsg.loops[l].is_root = true; }
}

fn calculate_nesting_level(lsg: LoopStructureGraph&) {
    for l in lsg.loops.len {
        if !lsg.loops[l].is_root && lsg.loops[l].parent == NONE { set_parent(lsg, l, ROOT); }
    }
    calculate_nesting_level_rec(lsg, ROOT, 0);
}

recursive fn calculate_nesting_level_rec(lsg: LoopStructureGraph&, l: i64, depth: i64) {
    lsg.loops[l].depth_level = depth;
    for i in lsg.loops[l].children.count {
        let child = at(lsg.runs, lsg.loops[l].children, i);
        calculate_nesting_level_rec(lsg, child, depth + 1);
        let inner = 1 + lsg.loops[child].nesting_level;
        let level = if lsg.loops[l].nesting_level > inner { lsg.loops[l].nesting_level } else { inner };
        set_nesting_level(lsg, l, level);
    }
}

struct UnionFindNode { parent: i64, bb: i64, loop_: i64, dfs_number: i64 }

// How a block takes part in loops.
let NON_HEADER = 0;
let REDUCIBLE = 1;
let SELF_LOOP = 2;
let IRREDUCIBLE = 3;
let DEAD = 4;

struct HavlakLoopFinder {
    sets: i64[>..]&,
    non_back_preds: List[>..]&,
    back_preds: List[>..]&,
    number: Dictionary&,
    header: i64[>..]&,
    kind: i64[>..]&,
    last: i64[>..]&,
    nodes: UnionFindNode[>..]&,
}

fn is_ancestor(f: HavlakLoopFinder&, w: i64, v: i64) -> bool {
    return w <= v && v <= f.last[w];
}

// The node's set, with every node passed on the way made to point at it.
fn find_set(f: HavlakLoopFinder&, start: i64) -> i64 {
    var node_list: i64[>..] = [];
    var node = start;
    while node != f.nodes[node].parent {
        let parent = f.nodes[node].parent;
        if parent != f.nodes[parent].parent { node_list.push(node); }
        node = parent;
    }
    let start_parent = f.nodes[start].parent;
    for iter in node_list { f.nodes[iter].parent = start_parent; }
    return node;
}

recursive fn do_dfs(f: HavlakLoopFinder&, cfg: ControlFlowGraph&, current_node: i64, current: i64) -> i64 {
    f.nodes[current] = UnionFindNode { parent: current, bb: current_node, loop_: NONE, dfs_number: current };
    dictionary_at_put(f.number, current_node, current);
    var last_id = current;
    for i in cfg.blocks[current_node].out_edges.count {
        let target = at(cfg.edges, cfg.blocks[current_node].out_edges, i);
        if dictionary_at(f.number, target) == UNVISITED { last_id = do_dfs(f, cfg, target, last_id + 1); }
    }
    f.last[current] = last_id;
    return last_id;
}

fn init_all_nodes(f: HavlakLoopFinder&, cfg: ControlFlowGraph&) {
    for name in cfg.blocks.len { dictionary_at_put(f.number, name, UNVISITED); }
    do_dfs(f, cfg, cfg.start_node, 0);
}

fn identify_edges(f: HavlakLoopFinder&, cfg: ControlFlowGraph&, size: i64) {
    for w in size {
        f.header[w] = 0;
        f.kind[w] = NON_HEADER;
        let node_w = f.nodes[w].bb;
        if node_w == NONE { f.kind[w] = DEAD; } else { process_edges(f, cfg, node_w, w); }
    }
}

fn process_edges(f: HavlakLoopFinder&, cfg: ControlFlowGraph&, node_w: i64, w: i64) {
    let in_edges = cfg.blocks[node_w].in_edges;
    for i in in_edges.count {
        let node_v = at(cfg.edges, in_edges, i);
        let v = dictionary_at(f.number, node_v);
        if v == NONE { fail("unnumbered block"); }
        if v != UNVISITED {
            if is_ancestor(f, w, v) { list_push(f.sets, f.back_preds[w], v); }
            else { set_add(f.sets, f.non_back_preds[w], v); }
        }
    }
}

fn step_d(f: HavlakLoopFinder&, w: i64, node_pool: i64[>..]&) {
    for i in f.back_preds[w].count {
        let v = at(f.sets, f.back_preds[w], i);
        if v != w { node_pool.push(find_set(f, v)); } else { f.kind[w] = SELF_LOOP; }
    }
}

fn step_e_process_non_back_preds(f: HavlakLoopFinder&, w: i64, node_pool: i64[>..]&, work_list: i64[>..]&, x: i64) {
    let preds = f.nodes[x].dfs_number;
    for i in f.non_back_preds[preds].count {
        let y = at(f.sets, f.non_back_preds[preds], i);
        let ydash = find_set(f, y);
        let ydash_number = f.nodes[ydash].dfs_number;
        if !is_ancestor(f, w, ydash_number) {
            f.kind[w] = IRREDUCIBLE;
            set_add(f.sets, f.non_back_preds[w], ydash_number);
        } else if ydash_number != w && !contains(node_pool, ydash) {
            work_list.push(ydash);
            node_pool.push(ydash);
        }
    }
}

fn set_loop_attributes(f: HavlakLoopFinder&, lsg: LoopStructureGraph&, w: i64, node_pool: i64[:], l: i64) {
    f.nodes[w].loop_ = l;
    for node in node_pool {
        f.header[f.nodes[node].dfs_number] = w;
        f.nodes[node].parent = w;
        let inner = f.nodes[node].loop_;
        if inner != NONE { set_parent(lsg, inner, l); }
        else { set_add(lsg.runs, lsg.loops[l].basic_blocks, f.nodes[node].bb); }
    }
}

fn find_loops(cfg: ControlFlowGraph&, lsg: LoopStructureGraph&) {
    if cfg.start_node == NONE { return; }
    let size = cfg.blocks.len;
    var sets: i64[>..] = [];
    var non_back_preds: List[>..] = [];
    var back_preds: List[>..] = [];
    var header: i64[>..] = [];
    var kind: i64[>..] = [];
    var last: i64[>..] = [];
    var nodes: UnionFindNode[>..] = [];
    for i in size {
        non_back_preds.push(list(sets));
        back_preds.push(list(sets));
        header.push(0);
        kind.push(NON_HEADER);
        last.push(0);
        nodes.push(UnionFindNode { parent: 0, bb: NONE, loop_: NONE, dfs_number: 0 });
    }
    var heads: i64[>..] = [NONE; 16];
    var entries: Entry[>..] = [];
    var number = Dictionary { heads: heads, entries: entries, size: 0 };
    var f = HavlakLoopFinder {
        sets: sets, non_back_preds: non_back_preds, back_preds: back_preds,
        number: number, header: header, kind: kind, last: last, nodes: nodes,
    };

    init_all_nodes(f, cfg);
    identify_edges(f, cfg, size);

    // The start node is the root of every other loop.
    f.header[0] = 0;
    var w = size - 1;
    while w >= 0 {
        // 'P' in Havlak's paper
        var node_pool: i64[>..] = [];
        let node_w = f.nodes[w].bb;
        if node_w != NONE {
            step_d(f, w, node_pool);
            var work_list: i64[>..] = [];
            work_list.append(node_pool[..]);
            if node_pool.len != 0 { f.kind[w] = REDUCIBLE; }
            var first = 0;
            while first < work_list.len {
                let x = work_list[first];
                first += 1;
                if f.non_back_preds[f.nodes[x].dfs_number].count > MAXNONBACKPREDS { return; }
                step_e_process_non_back_preds(f, w, node_pool, work_list, x);
            }
            if node_pool.len != 0 || f.kind[w] == SELF_LOOP {
                let l = create_new_loop(lsg, node_w, f.kind[w] != IRREDUCIBLE);
                set_loop_attributes(f, lsg, w, node_pool, l);
            }
        }
        w -= 1;
    }
}

fn build_diamond(cfg: ControlFlowGraph&, start: i64) -> i64 {
    let bb0 = start;
    add_edge(cfg, bb0, bb0 + 1);
    add_edge(cfg, bb0, bb0 + 2);
    add_edge(cfg, bb0 + 1, bb0 + 3);
    add_edge(cfg, bb0 + 2, bb0 + 3);
    return bb0 + 3;
}

fn build_connect(cfg: ControlFlowGraph&, start: i64, end: i64) {
    add_edge(cfg, start, end);
}

fn build_straight(cfg: ControlFlowGraph&, start: i64, n: i64) -> i64 {
    for i in n { build_connect(cfg, start + i, start + i + 1); }
    return start + n;
}

fn build_base_loop(cfg: ControlFlowGraph&, from: i64) -> i64 {
    let header = build_straight(cfg, from, 1);
    let diamond1 = build_diamond(cfg, header);
    let d11 = build_straight(cfg, diamond1, 1);
    let diamond2 = build_diamond(cfg, d11);
    let footer = build_straight(cfg, diamond2, 1);
    build_connect(cfg, diamond2, d11);
    build_connect(cfg, diamond1, header);
    build_connect(cfg, footer, from);
    return build_straight(cfg, footer, 1);
}

fn construct_simple_cfg(cfg: ControlFlowGraph&) {
    create_node(cfg, 0);
    build_base_loop(cfg, 0);
    create_node(cfg, 1);
    add_edge(cfg, 0, 2);
}

fn construct_cfg(cfg: ControlFlowGraph&, par_loops: i64, ppar_loops: i64, pppar_loops: i64) {
    var n = 2;
    for i in par_loops {
        create_node(cfg, n + 1);
        build_connect(cfg, 2, n + 1);
        n += 1;
        for j in ppar_loops {
            let top = n;
            n = build_straight(cfg, n, 1);
            for k in pppar_loops { n = build_base_loop(cfg, n); }
            let bottom = build_straight(cfg, n, 1);
            build_connect(cfg, n, top);
            n = bottom;
        }
        build_connect(cfg, n, 1);
    }
}

fn fail(message: const u8[:]) {
    write_stderr(str(message, "\n"));
    exit(1);
}

// The loops found again, numbered on from `found`, and the number after them.
fn find_again(cfg: ControlFlowGraph&, found: i64) -> i64 {
    var loops: SimpleLoop[>..] = [];
    var runs: i64[>..] = [];
    var lsg = loop_structure_graph(loops, runs, found);
    find_loops(cfg, lsg);
    return lsg.loop_counter;
}

fn main() {
    let find_loop_iterations, ok = parse_int(args()[1]);
    guard ok else { abort("usage: havlak N"); }
    let dummy_loops = 1500;

    var blocks: BasicBlock[>..] = [];
    var edges: i64[>..] = [];
    var cfg = ControlFlowGraph { blocks: blocks, edges: edges, start_node: NONE, edge_count: 0 };
    var loops: SimpleLoop[>..] = [];
    var runs: i64[>..] = [];
    var lsg = loop_structure_graph(loops, runs, 0);
    create_node(cfg, 0);

    construct_simple_cfg(cfg);
    for i in dummy_loops { find_loops(cfg, lsg); }
    construct_cfg(cfg, 10, 10, 5);
    find_loops(cfg, lsg);
    var found = 0;
    for i in find_loop_iterations { found = find_again(cfg, found); }
    calculate_nesting_level(lsg);

    let num_loops = lsg.loops.len;
    let num_nodes = cfg.blocks.len;
    print(if num_loops == 6102 && num_nodes == 5213 { "verified" } else { "wrong" });
    print("loops: ", num_loops);
    print("blocks: ", num_nodes);
    print("deepest nesting: ", lsg.loops[ROOT].nesting_level);
    print("loops found again: ", found);
}
