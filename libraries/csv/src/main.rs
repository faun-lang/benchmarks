// Csv: parse, decode, encode and stream CSV with the csv crate.

use csv::{Reader, ReaderBuilder, StringRecord, WriterBuilder};
use serde::Deserialize;
use std::error::Error;
use std::io::Read;

#[derive(Deserialize)]
struct Trip {
    id: u64,
    city: String,
    note: String,
    distance: f64,
    riders: Option<u64>,
}

fn records(text: &str) -> csv::Result<Vec<StringRecord>> {
    ReaderBuilder::new()
        .has_headers(false)
        .flexible(true)
        .from_reader(text.as_bytes())
        .into_records()
        .collect()
}

fn parse(document: &str, rounds: u64) -> Result<(), Box<dyn Error>> {
    let (mut rows, mut bytes) = (0, 0);
    for round in 0..rounds {
        let found = records(&format!("{round}\n{document}"))?;
        rows += found.len();
        bytes += found.iter().flatten().map(str::len).sum::<usize>();
    }
    println!("{rows} {bytes}");
    Ok(())
}

fn decode(document: &str, rounds: u64) -> Result<(), Box<dyn Error>> {
    let (header, body) = document.split_once('\n').ok_or("no header")?;
    let (mut bytes, mut count, mut distance) = (0, 0, 0.0);
    for round in 0..rounds {
        let text = format!("{header}\n{round},,,0,\n{body}");
        let trips = Reader::from_reader(text.as_bytes())
            .into_deserialize()
            .collect::<csv::Result<Vec<Trip>>>()?;
        for trip in &trips {
            bytes += trip.city.len() + trip.note.len();
            count += trip.id + trip.riders.unwrap_or(0);
            distance += trip.distance;
        }
    }
    println!("{bytes} {count} {}", distance.to_bits());
    Ok(())
}

fn encode(document: &str, rounds: u64) -> Result<(), Box<dyn Error>> {
    let rows = records(document)?;
    let mut bytes = 0;
    for round in 0..rounds {
        let mut writer = WriterBuilder::new().flexible(true).from_writer(Vec::new());
        writer.write_record([round.to_string()])?;
        for row in &rows {
            writer.write_record(row)?;
        }
        bytes += writer.into_inner()?.len();
    }
    println!("{bytes}");
    Ok(())
}

fn stream() -> Result<(), Box<dyn Error>> {
    let mut reader = Reader::from_reader(std::io::stdin().lock());
    let id = reader
        .headers()?
        .iter()
        .position(|name| name == "id")
        .ok_or("no id")?;
    let mut record = StringRecord::new();
    let mut sum = 0;
    while reader.read_record(&mut record)? {
        sum += record[id].parse::<u64>()?;
    }
    println!("{sum}");
    Ok(())
}

fn main() -> Result<(), Box<dyn Error>> {
    let mut args = std::env::args().skip(1);
    let case = args.next().ok_or("no case")?;
    let rounds = args.next().ok_or("no rounds")?.parse()?;
    if case == "stream" {
        return stream();
    }
    let mut document = String::new();
    std::io::stdin().read_to_string(&mut document)?;
    match case.as_str() {
        "parse-plain" | "parse-quoted" => parse(&document, rounds),
        "decode-trips" => decode(&document, rounds),
        "encode" => encode(&document, rounds),
        _ => Err("unknown case".into()),
    }
}
