// Json: parse, decode and encode JSON documents with serde_json.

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

fn parse(document: &str, rounds: u64) -> Result<(), Box<dyn Error>> {
    let mut totals = Totals::default();
    for round in 0..rounds {
        let value: Value = serde_json::from_str(&format!("[{round},{document}]"))?;
        add(&mut totals, &value);
    }
    println!(
        "{} {} {}",
        totals.values,
        totals.bytes,
        totals.sum.to_bits()
    );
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
        "decode-orders" => decode(&document, rounds),
        "encode-orders" => encode_orders(&document, rounds),
        "encode-numbers" | "encode-text" => encode(&document, rounds, serde_json::to_string),
        "pretty-message" => encode(&document, rounds, serde_json::to_string_pretty),
        _ => Err("unknown case".into()),
    }
}
