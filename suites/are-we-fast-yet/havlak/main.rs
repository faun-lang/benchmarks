// Havlak: finds the loops of a small control flow graph 1500 times, then those
// of a graph of 5213 blocks N + 1 times.
// A Rust translation of Are We Fast Yet's benchmarks/C++/src/havlak.h
// (Apache-2.0, Google's loop recognition benchmark as AWFY adapted it), changed
// to take as its size how many times the large graph's loops are found again,
// where AWFY fixes that at 50 and varies the small graph's 1500, and to print
// what it found. Blocks, loops and union-find nodes live in vectors and name
// each other by index, sets are vectors searched before each addition, and
// AWFY's IdentityDictionary is written out for blocks.
// Each search found again numbers its loops on from the last one's.

const UNVISITED: i32 = i32::MAX;
const MAXNONBACKPREDS: usize = 32 * 1024;

struct BasicBlock {
    in_edges: Vec<usize>,
    out_edges: Vec<usize>,
}

// AWFY's IdentityDictionary from blocks to numbers: chained buckets, hashed by
// the block's name, that double when they hold more entries than buckets.
struct Dictionary {
    buckets: Vec<Vec<(u32, usize, i32)>>,
    size: usize,
}

impl Dictionary {
    fn new() -> Self {
        Dictionary {
            buckets: (0..16).map(|_| Vec::new()).collect(),
            size: 0,
        }
    }

    fn hash(key: usize) -> u32 {
        let h = key as u32;
        h ^ (h >> 16)
    }

    fn at(&self, key: usize) -> Option<i32> {
        let h = Self::hash(key);
        let bucket = &self.buckets[(h as usize) & (self.buckets.len() - 1)];
        bucket.iter().find(|e| e.0 == h && e.1 == key).map(|e| e.2)
    }

    fn at_put(&mut self, key: usize, value: i32) {
        let h = Self::hash(key);
        let mask = self.buckets.len() - 1;
        let bucket = &mut self.buckets[(h as usize) & mask];
        if let Some(e) = bucket.iter_mut().find(|e| e.0 == h && e.1 == key) {
            e.2 = value;
            return;
        }
        bucket.push((h, key, value));
        self.size += 1;
        if self.size > self.buckets.len() {
            self.resize();
        }
    }

    fn resize(&mut self) {
        let old_capacity = self.buckets.len();
        let old = std::mem::take(&mut self.buckets);
        self.buckets = (0..old_capacity * 2).map(|_| Vec::new()).collect();
        for (i, bucket) in old.into_iter().enumerate() {
            for e in bucket {
                let at = if (e.0 as usize) & old_capacity == 0 {
                    i
                } else {
                    i + old_capacity
                };
                self.buckets[at].push(e);
            }
        }
    }
}

struct ControlFlowGraph {
    basic_block_map: Vec<Option<BasicBlock>>,
    start_node: Option<usize>,
    edge_count: usize,
}

impl ControlFlowGraph {
    fn new() -> Self {
        ControlFlowGraph {
            basic_block_map: Vec::new(),
            start_node: None,
            edge_count: 0,
        }
    }

    fn create_node(&mut self, name: usize) -> usize {
        if name >= self.basic_block_map.len() {
            self.basic_block_map.resize_with(name + 1, || None);
        }
        if self.basic_block_map[name].is_none() {
            let block = BasicBlock {
                in_edges: Vec::with_capacity(2),
                out_edges: Vec::with_capacity(2),
            };
            self.basic_block_map[name] = Some(block);
        }
        if self.num_nodes() == 1 {
            self.start_node = Some(name);
        }
        name
    }

    fn add_edge(&mut self, from: usize, to: usize) {
        let from = self.create_node(from);
        let to = self.create_node(to);
        self.block_mut(from).out_edges.push(to);
        self.block_mut(to).in_edges.push(from);
        self.edge_count += 1;
    }

    fn num_nodes(&self) -> usize {
        self.basic_block_map.len()
    }

    fn block(&self, name: usize) -> &BasicBlock {
        self.basic_block_map[name].as_ref().expect("no such block")
    }

    fn block_mut(&mut self, name: usize) -> &mut BasicBlock {
        self.basic_block_map[name].as_mut().expect("no such block")
    }
}

fn set_add(set: &mut Vec<usize>, e: usize) {
    if !set.contains(&e) {
        set.push(e);
    }
}

#[allow(dead_code)]
struct SimpleLoop {
    basic_blocks: Vec<usize>,
    children: Vec<usize>,
    parent: Option<usize>,
    header: Option<usize>,
    is_reducible: bool,
    is_root: bool,
    nesting_level: i32,
    counter: i32,
    depth_level: i32,
}

struct LoopStructureGraph {
    loops: Vec<SimpleLoop>,
    loop_counter: i32,
}

impl LoopStructureGraph {
    const ROOT: usize = 0;

    // The loops are numbered from loop_counter on.
    fn new(loop_counter: i32) -> Self {
        let mut lsg = LoopStructureGraph {
            loops: Vec::new(),
            loop_counter,
        };
        lsg.create_new_loop(None, true);
        lsg.set_nesting_level(Self::ROOT, 0);
        lsg
    }

    fn create_new_loop(&mut self, bb: Option<usize>, is_reducible: bool) -> usize {
        let counter = self.loop_counter;
        self.loop_counter += 1;
        self.loops.push(SimpleLoop {
            basic_blocks: bb.into_iter().collect(),
            children: Vec::new(),
            parent: None,
            header: bb,
            is_reducible,
            is_root: false,
            nesting_level: 0,
            counter,
            depth_level: 0,
        });
        self.loops.len() - 1
    }

    fn set_parent(&mut self, l: usize, parent: usize) {
        self.loops[l].parent = Some(parent);
        set_add(&mut self.loops[parent].children, l);
    }

    fn set_nesting_level(&mut self, l: usize, level: i32) {
        self.loops[l].nesting_level = level;
        if level == 0 {
            self.loops[l].is_root = true;
        }
    }

    fn calculate_nesting_level(&mut self) {
        for l in 0..self.loops.len() {
            if !self.loops[l].is_root && self.loops[l].parent.is_none() {
                self.set_parent(l, Self::ROOT);
            }
        }
        self.calculate_nesting_level_rec(Self::ROOT, 0);
    }

    fn calculate_nesting_level_rec(&mut self, l: usize, depth: i32) {
        self.loops[l].depth_level = depth;
        for i in 0..self.loops[l].children.len() {
            let child = self.loops[l].children[i];
            self.calculate_nesting_level_rec(child, depth + 1);
            let level = self.loops[l]
                .nesting_level
                .max(1 + self.loops[child].nesting_level);
            self.set_nesting_level(l, level);
        }
    }

    fn num_loops(&self) -> usize {
        self.loops.len()
    }
}

#[derive(Clone, Copy)]
struct UnionFindNode {
    parent: usize,
    bb: Option<usize>,
    loop_: Option<usize>,
    dfs_number: i32,
}

#[derive(Clone, Copy, PartialEq)]
enum BasicBlockClass {
    NonHeader,
    Reducible,
    SelfLoop,
    Irreducible,
    Dead,
}

struct HavlakLoopFinder<'a> {
    cfg: &'a ControlFlowGraph,
    lsg: &'a mut LoopStructureGraph,
    non_back_preds: Vec<Vec<i32>>,
    back_preds: Vec<Vec<i32>>,
    number: Dictionary,
    header: Vec<i32>,
    kind: Vec<BasicBlockClass>,
    last: Vec<i32>,
    nodes: Vec<UnionFindNode>,
}

impl<'a> HavlakLoopFinder<'a> {
    fn new(cfg: &'a ControlFlowGraph, lsg: &'a mut LoopStructureGraph) -> Self {
        HavlakLoopFinder {
            cfg,
            lsg,
            non_back_preds: Vec::new(),
            back_preds: Vec::new(),
            number: Dictionary::new(),
            header: Vec::new(),
            kind: Vec::new(),
            last: Vec::new(),
            nodes: Vec::new(),
        }
    }

    fn is_ancestor(&self, w: usize, v: usize) -> bool {
        w <= v && v as i32 <= self.last[w]
    }

    // The node's set, with every node passed on the way made to point at it.
    fn find_set(&mut self, start: usize) -> usize {
        let mut node_list = Vec::new();
        let mut node = start;
        while node != self.nodes[node].parent {
            let parent = self.nodes[node].parent;
            if parent != self.nodes[parent].parent {
                node_list.push(node);
            }
            node = parent;
        }
        let start_parent = self.nodes[start].parent;
        for iter in node_list {
            self.nodes[iter].parent = start_parent;
        }
        node
    }

    fn do_dfs(&mut self, current_node: usize, current: usize) -> usize {
        self.nodes[current] = UnionFindNode {
            parent: current,
            bb: Some(current_node),
            loop_: None,
            dfs_number: current as i32,
        };
        self.number.at_put(current_node, current as i32);
        let mut last_id = current;
        let cfg = self.cfg;
        for &target in &cfg.block(current_node).out_edges {
            if self.number.at(target) == Some(UNVISITED) {
                last_id = self.do_dfs(target, last_id + 1);
            }
        }
        self.last[current] = last_id as i32;
        last_id
    }

    fn init_all_nodes(&mut self) {
        for name in 0..self.cfg.num_nodes() {
            self.number.at_put(name, UNVISITED);
        }
        self.do_dfs(self.cfg.start_node.expect("no start node"), 0);
    }

    fn identify_edges(&mut self, size: usize) {
        for w in 0..size {
            self.header[w] = 0;
            self.kind[w] = BasicBlockClass::NonHeader;
            match self.nodes[w].bb {
                None => self.kind[w] = BasicBlockClass::Dead,
                Some(node_w) => self.process_edges(node_w, w),
            }
        }
    }

    fn process_edges(&mut self, node_w: usize, w: usize) {
        let cfg = self.cfg;
        for &node_v in &cfg.block(node_w).in_edges {
            let v = self.number.at(node_v).expect("unnumbered block");
            if v != UNVISITED {
                if self.is_ancestor(w, v as usize) {
                    self.back_preds[w].push(v);
                } else if !self.non_back_preds[w].contains(&v) {
                    self.non_back_preds[w].push(v);
                }
            }
        }
    }

    fn find_loops(&mut self) {
        let Some(_) = self.cfg.start_node else {
            return;
        };
        let size = self.cfg.num_nodes();
        self.non_back_preds = vec![Vec::new(); size];
        self.back_preds = vec![Vec::new(); size];
        self.header = vec![0; size];
        self.kind = vec![BasicBlockClass::NonHeader; size];
        self.last = vec![0; size];
        self.nodes = vec![
            UnionFindNode {
                parent: 0,
                bb: None,
                loop_: None,
                dfs_number: 0
            };
            size
        ];

        self.init_all_nodes();
        self.identify_edges(size);

        // The start node is the root of every other loop.
        self.header[0] = 0;
        for w in (0..size).rev() {
            // 'P' in Havlak's paper
            let mut node_pool = Vec::new();
            if let Some(node_w) = self.nodes[w].bb {
                self.step_d(w, &mut node_pool);
                let mut work_list = node_pool.clone();
                if !node_pool.is_empty() {
                    self.kind[w] = BasicBlockClass::Reducible;
                }
                let mut first = 0;
                while first < work_list.len() {
                    let x = work_list[first];
                    first += 1;
                    let preds = self.nodes[x].dfs_number as usize;
                    if self.non_back_preds[preds].len() > MAXNONBACKPREDS {
                        return;
                    }
                    self.step_e_process_non_back_preds(w, &mut node_pool, &mut work_list, x);
                }
                if !node_pool.is_empty() || self.kind[w] == BasicBlockClass::SelfLoop {
                    let is_reducible = self.kind[w] != BasicBlockClass::Irreducible;
                    let l = self.lsg.create_new_loop(Some(node_w), is_reducible);
                    self.set_loop_attributes(w, &node_pool, l);
                }
            }
        }
    }

    fn step_d(&mut self, w: usize, node_pool: &mut Vec<usize>) {
        for i in 0..self.back_preds[w].len() {
            let v = self.back_preds[w][i] as usize;
            if v != w {
                let set = self.find_set(v);
                node_pool.push(set);
            } else {
                self.kind[w] = BasicBlockClass::SelfLoop;
            }
        }
    }

    fn step_e_process_non_back_preds(
        &mut self,
        w: usize,
        node_pool: &mut Vec<usize>,
        work_list: &mut Vec<usize>,
        x: usize,
    ) {
        let preds = self.nodes[x].dfs_number as usize;
        for i in 0..self.non_back_preds[preds].len() {
            let y = self.non_back_preds[preds][i] as usize;
            let ydash = self.find_set(y);
            let ydash_number = self.nodes[ydash].dfs_number;
            if !self.is_ancestor(w, ydash_number as usize) {
                self.kind[w] = BasicBlockClass::Irreducible;
                if !self.non_back_preds[w].contains(&ydash_number) {
                    self.non_back_preds[w].push(ydash_number);
                }
            } else if ydash_number as usize != w && !node_pool.contains(&ydash) {
                work_list.push(ydash);
                node_pool.push(ydash);
            }
        }
    }

    fn set_loop_attributes(&mut self, w: usize, node_pool: &[usize], l: usize) {
        self.nodes[w].loop_ = Some(l);
        for &node in node_pool {
            self.header[self.nodes[node].dfs_number as usize] = w as i32;
            self.nodes[node].parent = w;
            match self.nodes[node].loop_ {
                Some(inner) => self.lsg.set_parent(inner, l),
                None => set_add(
                    &mut self.lsg.loops[l].basic_blocks,
                    self.nodes[node].bb.unwrap(),
                ),
            }
        }
    }
}

struct LoopTesterApp {
    cfg: ControlFlowGraph,
    lsg: LoopStructureGraph,
}

impl LoopTesterApp {
    fn new() -> Self {
        let mut app = LoopTesterApp {
            cfg: ControlFlowGraph::new(),
            lsg: LoopStructureGraph::new(0),
        };
        app.cfg.create_node(0);
        app
    }

    fn build_diamond(&mut self, start: usize) -> usize {
        let bb0 = start;
        self.cfg.add_edge(bb0, bb0 + 1);
        self.cfg.add_edge(bb0, bb0 + 2);
        self.cfg.add_edge(bb0 + 1, bb0 + 3);
        self.cfg.add_edge(bb0 + 2, bb0 + 3);
        bb0 + 3
    }

    fn build_connect(&mut self, start: usize, end: usize) {
        self.cfg.add_edge(start, end);
    }

    fn build_straight(&mut self, start: usize, n: usize) -> usize {
        for i in 0..n {
            self.build_connect(start + i, start + i + 1);
        }
        start + n
    }

    fn build_base_loop(&mut self, from: usize) -> usize {
        let header = self.build_straight(from, 1);
        let diamond1 = self.build_diamond(header);
        let d11 = self.build_straight(diamond1, 1);
        let diamond2 = self.build_diamond(d11);
        let footer = self.build_straight(diamond2, 1);
        self.build_connect(diamond2, d11);
        self.build_connect(diamond1, header);
        self.build_connect(footer, from);
        self.build_straight(footer, 1)
    }

    fn construct_simple_cfg(&mut self) {
        self.cfg.create_node(0);
        self.build_base_loop(0);
        self.cfg.create_node(1);
        self.cfg.add_edge(0, 2);
    }

    fn construct_cfg(&mut self, par_loops: usize, ppar_loops: usize, pppar_loops: usize) {
        let mut n = 2;
        for _ in 0..par_loops {
            self.cfg.create_node(n + 1);
            self.build_connect(2, n + 1);
            n += 1;
            for _ in 0..ppar_loops {
                let top = n;
                n = self.build_straight(n, 1);
                for _ in 0..pppar_loops {
                    n = self.build_base_loop(n);
                }
                let bottom = self.build_straight(n, 1);
                self.build_connect(n, top);
                n = bottom;
            }
            self.build_connect(n, 1);
        }
    }

    fn find_loops(cfg: &ControlFlowGraph, lsg: &mut LoopStructureGraph) {
        HavlakLoopFinder::new(cfg, lsg).find_loops();
    }
}

fn main() {
    let find_loop_iterations: usize = match std::env::args().nth(1).and_then(|a| a.parse().ok()) {
        Some(n) if n > 0 => n,
        _ => {
            eprintln!("usage: havlak FIND-LOOP-ITERATIONS");
            std::process::exit(2);
        }
    };
    let dummy_loops = 1500;

    let mut app = LoopTesterApp::new();
    app.construct_simple_cfg();
    for _ in 0..dummy_loops {
        LoopTesterApp::find_loops(&app.cfg, &mut app.lsg);
    }
    app.construct_cfg(10, 10, 5);
    LoopTesterApp::find_loops(&app.cfg, &mut app.lsg);
    let mut found = 0;
    for _ in 0..find_loop_iterations {
        let mut l = LoopStructureGraph::new(found);
        LoopTesterApp::find_loops(&app.cfg, &mut l);
        found = l.loop_counter;
    }
    app.lsg.calculate_nesting_level();

    let loops = app.lsg.num_loops();
    let nodes = app.cfg.num_nodes();
    println!(
        "{}",
        if loops == 6102 && nodes == 5213 {
            "verified"
        } else {
            "wrong"
        }
    );
    println!("loops: {loops}");
    println!("blocks: {nodes}");
    println!(
        "deepest nesting: {}",
        app.lsg.loops[LoopStructureGraph::ROOT].nesting_level
    );
    println!("loops found again: {found}");
}
