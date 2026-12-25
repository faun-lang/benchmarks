// Protobuf: decode and encode messages with prost.

use prost::Message;
use std::collections::HashMap;
use std::error::Error;
use std::io::Read;

#[derive(Clone, PartialEq, Message)]
struct Purchase {
    #[prost(uint64, tag = "1")]
    id: u64,
    #[prost(string, tag = "2")]
    customer: String,
    #[prost(enumeration = "Status", tag = "3")]
    status: i32,
    #[prost(message, repeated, tag = "4")]
    items: Vec<Item>,
    #[prost(message, optional, tag = "5")]
    address: Option<Address>,
    #[prost(string, optional, tag = "6")]
    note: Option<String>,
    #[prost(oneof = "Payment", tags = "7, 8")]
    payment: Option<Payment>,
    #[prost(map = "string, string", tag = "9")]
    labels: HashMap<String, String>,
    #[prost(fixed64, tag = "10")]
    created: u64,
}

#[derive(Clone, PartialEq, prost::Oneof)]
enum Payment {
    #[prost(string, tag = "7")]
    Card(String),
    #[prost(double, tag = "8")]
    Cash(f64),
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, prost::Enumeration)]
#[repr(i32)]
enum Status {
    Unspecified = 0,
    Paid = 1,
    Sent = 2,
}

#[derive(Clone, PartialEq, Message)]
struct Item {
    #[prost(string, tag = "1")]
    name: String,
    #[prost(uint32, tag = "2")]
    count: u32,
    #[prost(sint64, tag = "3")]
    cents: i64,
}

#[derive(Clone, PartialEq, Message)]
struct Address {
    #[prost(string, tag = "1")]
    street: String,
    #[prost(string, tag = "2")]
    city: String,
    #[prost(string, tag = "3")]
    country: String,
}

#[derive(Clone, PartialEq, Message)]
struct Series {
    #[prost(string, tag = "1")]
    name: String,
    #[prost(uint64, repeated, tag = "2")]
    times: Vec<u64>,
    #[prost(sint32, repeated, tag = "3")]
    changes: Vec<i32>,
    #[prost(double, repeated, tag = "4")]
    values: Vec<f64>,
}

/// A purchase that is only the number of a round.
fn numbered_purchase(round: u64) -> Purchase {
    Purchase {
        id: round,
        ..Default::default()
    }
}

/// Readings that are only the number of a round.
fn numbered_series(round: u64) -> Series {
    Series {
        times: vec![round],
        ..Default::default()
    }
}

fn read_all<M: Message + Default>(mut bytes: &[u8]) -> Result<Vec<M>, prost::DecodeError> {
    let mut messages = Vec::new();
    while !bytes.is_empty() {
        messages.push(M::decode_length_delimited(&mut bytes)?);
    }
    Ok(messages)
}

fn write_all<M: Message>(messages: &[M]) -> Result<Vec<u8>, prost::EncodeError> {
    let mut bytes = Vec::new();
    for message in messages {
        message.encode_length_delimited(&mut bytes)?;
    }
    Ok(bytes)
}

/// The messages of a round: one with its number, and the input's.
fn read_round<M: Message + Default>(first: M, input: &[u8]) -> Result<Vec<M>, prost::DecodeError> {
    read_all(&[&first.encode_length_delimited_to_vec(), input].concat())
}

/// What the purchase's items cost, with its number.
fn worth(purchase: &Purchase) -> i64 {
    let items = purchase.items.iter();
    let cents: i64 = items.map(|item| item.cents * i64::from(item.count)).sum();
    (purchase.id % 1000) as i64 + cents
}

fn decode_orders(input: &[u8], rounds: u64) -> Result<(), Box<dyn Error>> {
    let mut total = 0;
    for round in 0..rounds {
        let purchases = read_round(numbered_purchase(round), input)?;
        total += purchases.iter().map(worth).sum::<i64>();
    }
    println!("{total}");
    Ok(())
}

fn decode_series(input: &[u8], rounds: u64) -> Result<(), Box<dyn Error>> {
    let (mut times, mut changes, mut values) = (0u64, 0i64, 0.0);
    for round in 0..rounds {
        for series in read_round(numbered_series(round), input)? {
            times = series
                .times
                .iter()
                .fold(times, |sum, time| sum.wrapping_add(*time));
            changes += series.changes.iter().copied().map(i64::from).sum::<i64>();
            values = series
                .values
                .iter()
                .fold(values, |sum: f64, value| sum + value);
        }
    }
    println!("{times} {changes} {}", values.to_bits());
    Ok(())
}

fn encode<M: Message + Default>(
    input: &[u8],
    rounds: u64,
    numbered: fn(u64) -> M,
) -> Result<(), Box<dyn Error>> {
    let mut messages = vec![M::default()];
    messages.extend(read_all(input)?);
    let mut bytes = 0;
    for round in 0..rounds {
        messages[0] = numbered(round);
        bytes += write_all(&messages)?.len();
    }
    println!("{bytes}");
    Ok(())
}

fn main() -> Result<(), Box<dyn Error>> {
    let mut arguments = std::env::args().skip(1);
    let case = arguments.next().ok_or("no case")?;
    let rounds = arguments.next().ok_or("no rounds")?.parse()?;
    let mut input = Vec::new();
    std::io::stdin().read_to_end(&mut input)?;
    match case.as_str() {
        "decode-orders" => decode_orders(&input, rounds),
        "encode-orders" => encode(&input, rounds, numbered_purchase),
        "decode-series" => decode_series(&input, rounds),
        "encode-series" => encode(&input, rounds, numbered_series),
        _ => Err("unknown case".into()),
    }
}
