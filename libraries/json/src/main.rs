// Json: parse, decode and encode JSON documents with serde_json.

mod borrowed;

use borrowed::Tree;
use serde::{Deserialize, Serialize};
use serde_json::Value;
use std::error::Error;

#[derive(Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
struct Item {
    sku: String,
    quantity: u32,
}

#[derive(Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
struct Order {
    id: u64,
    customer: String,
    paid: bool,
    total: f64,
    items: Vec<Item>,
}

#[derive(Default)]
struct Totals {
    values: usize,
    bytes: usize,
    sum: f64,
}

impl Totals {
    fn print(&self) {
        println!("{} {} {}", self.values, self.bytes, self.sum.to_bits());
    }
}

/// Count a value and everything in it: the bytes of each string and name,
/// and each number.
fn add(totals: &mut Totals, value: &Value) {
    totals.values += 1;
    match value {
        Value::Number(number) => totals.sum += number.as_f64().unwrap_or(0.0),
        Value::String(string) => totals.bytes += string.len(),
        Value::Array(items) => items.iter().for_each(|item| add(totals, item)),
        Value::Object(members) => {
            for (name, item) in members {
                totals.bytes += name.len();
                add(totals, item);
            }
        }
        Value::Null | Value::Bool(_) => {}
    }
}

/// The same count, of the tree that borrows from the document.
fn add_tree(totals: &mut Totals, tree: &Tree) {
    totals.values += 1;
    match tree {
        Tree::Int(number) => totals.sum += *number as f64,
        Tree::Float(number) => totals.sum += number,
        Tree::String(string) => totals.bytes += string.0.len(),
        Tree::Array(items) => items.iter().for_each(|item| add_tree(totals, item)),
        Tree::Object(members) => {
            for (name, item) in members {
                totals.bytes += name.0.len();
                add_tree(totals, item);
            }
        }
        Tree::Null | Tree::Bool => {}
    }
}

fn parse_borrowed(document: &str, rounds: u64) -> Result<(), Box<dyn Error>> {
    let mut totals = Totals::default();
    for round in 0..rounds {
        let text = format!("[{round},{document}]");
        let tree: Tree = serde_json::from_str(&text)?;
        add_tree(&mut totals, &tree);
    }
    totals.print();
    Ok(())
}

fn parse(document: &str, rounds: u64) -> Result<(), Box<dyn Error>> {
    let mut totals = Totals::default();
    for round in 0..rounds {
        let value: Value = serde_json::from_str(&format!("[{round},{document}]"))?;
        add(&mut totals, &value);
    }
    totals.print();
    Ok(())
}

fn decode(document: &str, rounds: u64) -> Result<(), Box<dyn Error>> {
    let (mut paid, mut quantity) = (0.0, 0);
    for round in 0..rounds {
        let (first, orders): (u64, Vec<Order>) =
            serde_json::from_str(&format!("[{round},{document}]"))?;
        quantity += first;
        for order in &orders {
            if order.paid {
                paid += order.total;
            }
            quantity += order
                .items
                .iter()
                .map(|item| u64::from(item.quantity))
                .sum::<u64>();
        }
    }
    println!("{} {quantity}", paid.to_bits());
    Ok(())
}

fn encode_orders(document: &str, rounds: u64) -> Result<(), Box<dyn Error>> {
    let orders: Vec<Order> = serde_json::from_str(document)?;
    let mut bytes = 0;
    for round in 0..rounds {
        bytes += serde_json::to_string(&(round, &orders))?.len();
    }
    println!("{bytes}");
    Ok(())
}

fn encode(
    document: &str,
    rounds: u64,
    write: fn(&Value) -> serde_json::Result<String>,
) -> Result<(), Box<dyn Error>> {
    let mut value: Value = serde_json::from_str(&format!("[0,{document}]"))?;
    let mut bytes = 0;
    for round in 0..rounds {
        value[0] = round.into();
        bytes += write(&value)?.len();
    }
    println!("{bytes}");
    Ok(())
}

fn main() -> Result<(), Box<dyn Error>> {
    let mut arguments = std::env::args().skip(1);
    let case = arguments.next().ok_or("no case")?;
    let rounds = arguments.next().ok_or("no rounds")?.parse()?;
    let document = std::io::read_to_string(std::io::stdin())?;
    match case.as_str() {
        "parse-message" | "parse-numbers" | "parse-text" => parse(&document, rounds),
        "borrow-message" | "borrow-numbers" | "borrow-text" => parse_borrowed(&document, rounds),
        "decode-orders" => decode(&document, rounds),
        "encode-orders" => encode_orders(&document, rounds),
        "encode-numbers" | "encode-text" => encode(&document, rounds, serde_json::to_string),
        "pretty-message" => encode(&document, rounds, serde_json::to_string_pretty),
        _ => Err("unknown case".into()),
    }
}
