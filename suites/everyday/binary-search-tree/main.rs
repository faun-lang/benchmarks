// Binary search tree: insert numbers into a tree, and print its size and height.

use std::cmp::Ordering;
use std::error::Error;
use std::io;

enum Tree<T> {
    Empty,
    Node(Box<(Tree<T>, T, Tree<T>)>),
}

impl<T: Ord> Tree<T> {
    fn insert(&mut self, item: T) {
        match self {
            Tree::Empty => *self = Tree::Node(Box::new((Tree::Empty, item, Tree::Empty))),
            Tree::Node(node) => match item.cmp(&node.1) {
                Ordering::Less => node.0.insert(item),
                Ordering::Greater => node.2.insert(item),
                Ordering::Equal => {}
            },
        }
    }

    fn size(&self) -> usize {
        match self {
            Tree::Empty => 0,
            Tree::Node(node) => node.0.size() + 1 + node.2.size(),
        }
    }

    fn height(&self) -> usize {
        match self {
            Tree::Empty => 0,
            Tree::Node(node) => 1 + node.0.height().max(node.2.height()),
        }
    }
}

fn main() -> Result<(), Box<dyn Error>> {
    let mut tree: Tree<u64> = Tree::Empty;
    for line in io::stdin().lines() {
        tree.insert(line?.parse()?);
    }
    println!("size {}\nheight {}", tree.size(), tree.height());
    Ok(())
}
