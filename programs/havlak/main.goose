// Havlak: find the loops of random control-flow graphs by Havlak's algorithm.
import std;
import os;

let outer_loops = 50;

struct Link { from: i64, to: i64 }

// A loop of ten blocks, three loops deep, as links between offsets from its first.
let base_loop: Link[15] = [
    Link { from: 0, to: 1 }, Link { from: 1, to: 2 }, Link { from: 1, to: 3 },
    Link { from: 2, to: 4 }, Link { from: 3, to: 4 }, Link { from: 4, to: 5 },
    Link { from: 5, to: 6 }, Link { from: 5, to: 7 }, Link { from: 6, to: 8 },
    Link { from: 7, to: 8 }, Link { from: 8, to: 9 }, Link { from: 8, to: 5 },
    Link { from: 4, to: 1 }, Link { from: 9, to: 0 }, Link { from: 9, to: 10 },
];

// Where a block's list lies in the array of them all.
struct Span { start: i64, count: i64 }

fn next_random(state: u64&) -> u64 {
    state += 0x9e3779b97f4a7c15;
    var z = state;
    z = (z ^ z >> 30) * 0xbf58476d1ce4e5b9;
    z = (z ^ z >> 27) * 0x94d049bb133111eb;
    return z ^ z >> 31;
}

// A loop from block `start` holding base loops and loops like itself, nested
// at most five deep; returns the block after it.
recursive fn nest(links: Link[>..]&, state: u64&, start: i64, depth: i64) -> i64 {
    let top = start;
    var at = start + 1;
    links.push(Link { from: top, to: at });
    for child in 1 + next_random(state) % 6 {
        if next_random(state) % 4 == 0 && depth < 5 {
            at = nest(links, state, at, depth + 1);
        } else {
            for link in base_loop { links.push(Link { from: at + link.from, to: at + link.to }); }
            at += 10;
        }
    }
    links.push(Link { from: at, to: at + 1 });
    links.push(Link { from: at, to: top });
    return at + 1;
}

// Each block's blocks at the other end of its links, outgoing or incoming,
// as spans of one array.
fn adjacency(links: Link[:], count: i64, outgoing: bool, spans: Span[>..]&, blocks: i64[>..]&) {
    spans.push_n(Span { start: 0, count: 0 }, count);
    for link in links {
        if outgoing { spans[link.from].count++; } else { spans[link.to].count++; }
    }
    for i in 1..count { spans[i].start = spans[i - 1].start + spans[i - 1].count; }
    var filled: i64[>..] = [];
    filled.push_n(0, count);
    blocks.push_n(0, links.len);
    for link in links {
        var at = link.to;
        var other = link.from;
        if outgoing {
            at = link.from;
            other = link.to;
        }
        blocks[spans[at].start + filled[at]] = other;
        filled[at]++;
    }
}

// Depth-first numbering: each block's number, the blocks in the order numbered,
// and the last number beneath each.
recursive fn search(spans: Span[:], successors: i64[:], number: i64[:], order: i64[>..]&, last: i64[:], at: i64) {
    let here = order.len;
    number[at] = here;
    order.push(at);
    let span = spans[at];
    for i in span.start..span.start + span.count {
        if number[successors[i]] < 0 { search(spans, successors, number, order, last, successors[i]); }
    }
    last[here] = order.len - 1;
}

recursive fn find(parent: i64[:], x: i64) -> i64 {
    if parent[x] != x { parent[x] = find(parent, parent[x]); }
    return parent[x];
}

// Adds the number of loops in the graph and the sum of their depths.
fn find_loops(links: Link[:], count: i64, loops: u64&, depths: u64&) {
    var successor_spans: Span[>..] = [];
    var successors: i64[>..] = [];
    adjacency(links, count, true, successor_spans, successors);
    var predecessor_spans: Span[>..] = [];
    var predecessors: i64[>..] = [];
    adjacency(links, count, false, predecessor_spans, predecessors);

    var number: i64[>..] = [];
    number.push_n(-1, count);
    var order: i64[>..] = [];
    var last: i64[>..] = [];
    last.push_n(0, count);
    search(successor_spans, successors, number, order, last, 0);

    // Each block's predecessors by number: back from beneath it, or other.
    var back_spans: Span[>..] = [];
    var back: i64[>..] = [];
    var other_spans: Span[>..] = [];
    var other: i64[>..] = [];
    for w in count {
        back_spans.push(Span { start: back.len, count: 0 });
        other_spans.push(Span { start: other.len, count: 0 });
        let span = predecessor_spans[order[w]];
        for i in span.start..span.start + span.count {
            let v = number[predecessors[i]];
            if w <= v && v <= last[w] {
                back.push(v);
                back_spans[w].count++;
            } else {
                other.push(v);
                other_spans[w].count++;
            }
        }
    }

    var parent: i64[>..] = [];
    var header: i64[>..] = [];
    for w in count {
        parent.push(w);
        header.push(w);
    }
    var pooled: bool[>..] = [];
    pooled.push_n(false, count);
    var is_header: bool[>..] = [];
    is_header.push_n(false, count);
    var pool: i64[>..] = [];
    var w = count - 1;
    while w >= 0 {
        pool.resize(0);
        let back_span = back_spans[w];
        for v in back[back_span.start..back_span.start + back_span.count] {
            if v == w {
                is_header[w] = true;
                continue;
            }
            let x = find(parent, v);
            if !pooled[x] {
                pooled[x] = true;
                pool.push(x);
            }
        }
        var i = 0;
        while i < pool.len {
            let span = other_spans[pool[i]];
            for j in span.start..span.start + span.count {
                let y = find(parent, other[j]);
                // A block outside the header's subtree would make the loop irreducible.
                if y != w && w <= y && y <= last[w] && !pooled[y] {
                    pooled[y] = true;
                    pool.push(y);
                }
            }
            i++;
        }
        if pool.len > 0 { is_header[w] = true; }
        for x in pool {
            parent[x] = w;
            header[x] = w;
        }
        w--;
    }

    // A header's own header was numbered before it, so its depth is known.
    var depth: i64[>..] = [];
    for v in count {
        if header[v] == v { depth.push(1); } else { depth.push(depth[header[v]] + 1); }
        if is_header[v] {
            loops++;
            depths += depth[v] as u64;
        }
    }
}

fn main() {
    let rounds, ok = parse_int(args()[1]);
    guard ok else { abort("usage: havlak ROUNDS"); }
    var state: u64 = 0;
    var loops: u64 = 0;
    var depths: u64 = 0;
    for round in rounds {
        var links: Link[>..] = [];
        links.push(Link { from: 0, to: 2 });
        var at = 2;
        for i in outer_loops { at = nest(links, state, at, 1); }
        links.push(Link { from: at, to: 1 });
        find_loops(links, at + 1, loops, depths);
    }
    print(loops, " ", depths);
}
