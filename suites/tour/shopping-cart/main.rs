// Shopping cart: change a cart, save it, and go back to what was saved.

use std::fmt::{self, Display, Formatter};
use std::io;

#[derive(Clone)]
struct Item {
    name: String,
    quantity: u64,
}

#[derive(Clone, Default)]
struct Cart(Vec<Item>);

impl Cart {
    fn add(&mut self, name: &str, quantity: u64) {
        match self.0.iter_mut().find(|item| item.name == name) {
            Some(item) => item.quantity += quantity,
            None => self.0.push(Item {
                name: name.to_string(),
                quantity,
            }),
        }
    }

    fn remove(&mut self, name: &str) {
        self.0.retain(|item| item.name != name);
    }
}

impl Display for Cart {
    fn fmt(&self, f: &mut Formatter) -> fmt::Result {
        if self.0.is_empty() {
            return write!(f, "nothing");
        }
        for (i, item) in self.0.iter().enumerate() {
            let comma = if i > 0 { ", " } else { "" };
            write!(f, "{comma}{} {}", item.name, item.quantity)?;
        }
        Ok(())
    }
}

fn main() -> io::Result<()> {
    let mut cart = Cart::default();
    let mut saved: Vec<Cart> = Vec::new();
    for line in io::stdin().lines() {
        let line = line?;
        let words: Vec<&str> = line.split(' ').collect();
        match words[..] {
            ["add", name, quantity] => cart.add(name, quantity.parse().unwrap_or(0)),
            ["remove", name] => cart.remove(name),
            ["save"] => saved.push(cart.clone()),
            ["undo"] => cart = saved.pop().unwrap_or(cart),
            _ => {}
        }
    }
    println!("in the cart: {cart}");
    println!("last saved: {}", saved.pop().unwrap_or_default());
    Ok(())
}
