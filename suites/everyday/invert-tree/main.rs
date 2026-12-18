// Invert tree: build a perfect binary tree, invert a copy of it twice, and
// check that it is the original again.

#[derive(Clone, PartialEq)]
enum Tree {
    Leaf,
    Node(Box<(Tree, u64, Tree)>),
}

impl Tree {
    // Its nodes numbered from n as a heap numbers them, so no two subtrees are equal.
    fn new(depth: u32, n: u64) -> Tree {
        match depth {
            0 => Tree::Leaf,
            _ => Tree::Node(Box::new((
                Tree::new(depth - 1, 2 * n),
                n,
                Tree::new(depth - 1, 2 * n + 1),
            ))),
        }
    }

    fn invert(&mut self) {
        if let Tree::Node(node) = self {
            let (left, _, right) = &mut **node;
            std::mem::swap(left, right);
            left.invert();
            right.invert();
        }
    }

    // Every node, the leaves among them.
    fn len(&self) -> u64 {
        match self {
            Tree::Leaf => 1,
            Tree::Node(node) => 1 + node.0.len() + node.2.len(),
        }
    }
}

fn main() {
    let depth = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(10);
    let tree = Tree::new(depth, 1);
    let mut back = tree.clone();
    back.invert();
    back.invert();
    let same = if back == tree { "True" } else { "False" };
    println!(
        "Depth {depth}: {} nodes, inverted twice is the same: {same}",
        tree.len()
    );
}
