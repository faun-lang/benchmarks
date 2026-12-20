// Binary search tree: insert numbers into a tree, and print its size and height.

use std::cmp::Ordering;
use std::error::Error;
use std::io;

enum Tree<T> {
    Empty,
    Node(Box<Node<T>>),
}

struct Node<T> {
    left: Tree<T>,
    item: T,
    right: Tree<T>,
}

impl<T: Ord> Tree<T> {
    fn insert(&mut self, item: T) {
        match self {
            Tree::Empty => {
                let (left, right) = (Tree::Empty, Tree::Empty);
                *self = Tree::Node(Box::new(Node { left, item, right }));
            }
            Tree::Node(node) => match item.cmp(&node.item) {
                Ordering::Less => node.left.insert(item),
                Ordering::Greater => node.right.insert(item),
                Ordering::Equal => {}
            },
        }
    }

    fn size(&self) -> usize {
        match self {
            Tree::Empty => 0,
            Tree::Node(node) => node.left.size() + 1 + node.right.size(),
        }
    }

    fn height(&self) -> usize {
        match self {
            Tree::Empty => 0,
            Tree::Node(node) => 1 + node.left.height().max(node.right.height()),
        }
    }
}

fn main() -> Result<(), Box<dyn Error>> {
    let mut tree = Tree::Empty;
    for line in io::stdin().lines() {
        tree.insert(line?.parse::<u64>()?);
    }
    println!("size {}\nheight {}", tree.size(), tree.height());
    Ok(())
}
