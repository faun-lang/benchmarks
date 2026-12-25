// Toml: parse, decode and encode TOML documents with the toml crate.

use serde::Deserialize;
use std::collections::HashMap;
use std::error::Error;
use toml::value::Datetime;
use toml::{Table, Value};

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Contact {
    team: String,
    pager: bool,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Owner {
    name: String,
    contact: Contact,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Limits {
    memory: u64,
    files: u64,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Service {
    host: String,
    port: u16,
    enabled: bool,
    weight: f64,
    tags: Vec<String>,
    since: Datetime,
    limits: Limits,
    owner: Owner,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Settings {
    round: u64,
    title: String,
    services: HashMap<String, Service>,
}

#[derive(Default)]
struct Totals {
    values: usize,
    bytes: usize,
    sum: f64,
}

/// Count a table's values and everything in them: the bytes of each string
/// and key, and each number.
fn add_table(totals: &mut Totals, table: &Table) {
    for (key, value) in table {
        totals.bytes += key.len();
        add(totals, value);
    }
}

fn add(totals: &mut Totals, value: &Value) {
    totals.values += 1;
    match value {
        Value::Integer(number) => totals.sum += *number as f64,
        Value::Float(number) => totals.sum += number,
        Value::String(string) => totals.bytes += string.len(),
        Value::Array(items) => items.iter().for_each(|item| add(totals, item)),
        Value::Table(table) => add_table(totals, table),
        Value::Boolean(_) | Value::Datetime(_) => {}
    }
}

fn parse(document: &str, rounds: u64) -> Result<(), Box<dyn Error>> {
    let mut totals = Totals::default();
    for round in 0..rounds {
        let table: Table = toml::from_str(&format!("round = {round}\n{document}"))?;
        add_table(&mut totals, &table);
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
    let (mut bytes, mut sum) = (0, 0);
    for round in 0..rounds {
        let settings: Settings = toml::from_str(&format!("round = {round}\n{document}"))?;
        sum += settings.round;
        bytes += settings.title.len();
        for service in settings.services.values() {
            let Service {
                host,
                port,
                limits,
                owner,
                ..
            } = service;
            if service.enabled && owner.contact.pager && service.weight > 1.0 {
                sum += u64::from(*port) + limits.memory + limits.files;
            }
            sum += u64::from(service.since.date.map_or(0, |date| date.year));
            bytes += host.len() + owner.name.len() + owner.contact.team.len();
            bytes += service.tags.iter().map(String::len).sum::<usize>();
        }
    }
    println!("{bytes} {sum}");
    Ok(())
}

fn encode(document: &str, rounds: u64) -> Result<(), Box<dyn Error>> {
    let mut table: Table = toml::from_str(&format!("round = 0\n{document}"))?;
    let mut bytes = 0;
    for round in 0..rounds {
        table["round"] = Value::Integer(round as i64);
        bytes += toml::to_string(&table)?.len();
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
        "parse-lock" | "parse-settings" => parse(&document, rounds),
        "decode-settings" => decode(&document, rounds),
        "encode-settings" => encode(&document, rounds),
        _ => Err("unknown case".into()),
    }
}
