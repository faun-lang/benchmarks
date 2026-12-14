// Binary trees: build and walk perfect trees, a heap allocation a node.

struct Tree {
    children: Option<(Box<Tree>, Box<Tree>)>,
}

impl Tree {
    fn new(depth: u32) -> Box<Tree> {
        let children = (depth > 0).then(|| (Tree::new(depth - 1), Tree::new(depth - 1)));
        Box::new(Tree { children })
    }

    fn count(&self) -> u64 {
        match &self.children {
            None => 1,
            Some((left, right)) => 1 + left.count() + right.count(),
        }
    }
}

const MIN_DEPTH: u32 = 4;

fn main() {
    let n: u32 = std::env::args()
        .nth(1)
        .and_then(|n| n.parse().ok())
        .expect("usage: binary-trees DEPTH");
    let max_depth = n.max(MIN_DEPTH + 2);

    let stretch = max_depth + 1;
    println!(
        "stretch tree of depth {stretch}\t check: {}",
        Tree::new(stretch).count()
    );

    let long_lived = Tree::new(max_depth);
    for depth in (MIN_DEPTH..=max_depth).step_by(2) {
        let iterations = 1u32 << (max_depth - depth + MIN_DEPTH);
        let check: u64 = (0..iterations).map(|_| Tree::new(depth).count()).sum();
        println!("{iterations}\t trees of depth {depth}\t check: {check}");
    }
    println!(
        "long lived tree of depth {max_depth}\t check: {}",
        long_lived.count()
    );
}
