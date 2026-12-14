// Unionfind: join n nodes in four passes of unions by rank with path compression, then count those that are not roots.
// A Rust translation of Lean 4's tests/bench/unionfind_clean.lean (Apache-2.0), changed to drop the fuel Lean needs to see that a walk ends.

type Node = usize;

#[derive(Clone, Copy, Default)]
struct NodeData {
    find: Node,
    rank: u32,
}

struct UfData {
    data: Vec<NodeData>,
}

impl UfData {
    fn capacity(&self) -> usize {
        self.data.len()
    }

    // The entry of `n`'s root, every node on the way pointed at it.
    fn find_entry(&mut self, n: Node) -> NodeData {
        let e = self.data[n];
        if e.find == n {
            return e;
        }
        let e1 = self.find_entry(e.find);
        self.data[n] = e1;
        e1
    }

    fn find(&mut self, n: Node) -> Node {
        self.find_entry(n).find
    }

    fn mk(&mut self) -> Node {
        let n = self.capacity();
        self.data.push(NodeData { find: n, rank: 1 });
        n
    }

    fn union(&mut self, n1: Node, n2: Node) {
        let r1 = self.find_entry(n1);
        let r2 = self.find_entry(n2);
        if r1.find == r2.find {
            return;
        }
        if r1.rank < r2.rank {
            self.data[r1.find] = NodeData {
                find: r2.find,
                ..Default::default()
            };
        } else if r1.rank == r2.rank {
            self.data[r1.find] = NodeData {
                find: r2.find,
                ..Default::default()
            };
            self.data[r2.find] = NodeData {
                rank: r2.rank + 1,
                ..r2
            };
        } else {
            self.data[r2.find] = NodeData {
                find: r1.find,
                ..Default::default()
            };
        }
    }

    fn mk_nodes(&mut self, n: usize) {
        for _ in 0..n {
            self.mk();
        }
    }

    // Each node joined with the one `d` after it.
    fn merge_pack(&mut self, d: usize) {
        let mut n = 0;
        while n + d < self.capacity() {
            self.union(n, n + d);
            n += 1;
        }
    }

    // How many nodes are not their own root.
    fn num_eqs(&mut self) -> usize {
        let mut r = 0;
        for n in 0..self.capacity() {
            if self.find(n) != n {
                r += 1;
            }
        }
        r
    }
}

fn test(n: usize) -> Result<usize, &'static str> {
    if n < 2 {
        return Err("input must be greater than 1");
    }
    let mut s = UfData {
        data: Vec::with_capacity(n),
    };
    s.mk_nodes(n);
    s.merge_pack(50000);
    s.merge_pack(10000);
    s.merge_pack(5000);
    s.merge_pack(1000);
    Ok(s.num_eqs())
}

fn main() {
    let n: usize = std::env::args()
        .nth(1)
        .and_then(|size| size.parse().ok())
        .expect("usage: unionfind N");
    match test(n) {
        Ok(v) => println!("ok {v}"),
        Err(e) => {
            println!("Error : {e}");
            std::process::exit(1);
        }
    }
}
