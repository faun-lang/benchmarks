// Perfect tree: build a perfect binary tree, and count its nodes.

enum Tree {
    Leaf,
    Node(Box<(Tree, Tree)>),
}

impl Tree {
    fn new(depth: u32) -> Tree {
        match depth {
            0 => Tree::Leaf,
            _ => Tree::Node(Box::new((Tree::new(depth - 1), Tree::new(depth - 1)))),
        }
    }

    // Every node, the leaves among them.
    fn len(&self) -> u64 {
        match self {
            Tree::Leaf => 1,
            Tree::Node(node) => 1 + node.0.len() + node.1.len(),
        }
    }
}

fn main() {
    let depth = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(10);
    let tree = Tree::new(depth);
    println!("Depth {depth}: {} nodes", tree.len());
}
