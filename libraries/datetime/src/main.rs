// Dates and times: moments in time zones, patterns and calendar arithmetic with
// jiff.

use jiff::civil::{Date, DateTime, date};
use jiff::tz::TimeZone;
use jiff::{Error, Timestamp, ToSpan, Unit, ZonedDateTime};
use std::io::Read;

fn converted(line: &str, zone: &TimeZone) -> Result<i64, Error> {
    let moment: Timestamp = line.parse()?;
    let text = moment
        .display_with_offset(zone.to_offset(moment))
        .to_string();
    Ok(text.as_bytes()[12].into())
}

fn logged(line: &str) -> Result<i64, Error> {
    let zoned = ZonedDateTime::strptime("%d/%b/%Y:%H:%M:%S %z", line)?;
    Ok(zoned.timestamp().as_second())
}

fn scheduled(line: &str, zone: &TimeZone) -> Result<i64, Error> {
    let datetime: DateTime = line.parse()?;
    let zoned = datetime.to_zoned_datetime(zone.clone())?;
    Ok(zoned.timestamp().as_second())
}

fn headed(line: &str, zone: &TimeZone) -> Result<i64, Error> {
    let moment = Timestamp::from_second(line.parse().unwrap())?;
    let zoned = moment.to_zoned_datetime(zone.clone());
    let text = zoned.strftime("%a, %d %b %Y %H:%M:%S %z").to_string();
    Ok(text.as_bytes()[18].into())
}

fn invoiced(line: &str, start: Date) -> Result<i64, Error> {
    let day = line.parse::<Date>()?.checked_add(1.month())?;
    let days = i64::from(day.last_of_month().day())
        + i64::from(day.weekday().to_monday_one_offset())
        + i64::from(day.iso_week_date().week());
    Ok(days + i64::from(start.until(day)?.get_days()))
}

fn aged(line: &str, next: &str, zone: &TimeZone) -> Result<i64, Error> {
    let earlier = Timestamp::from_second(line.parse().unwrap())?;
    let later = Timestamp::from_second(next.parse().unwrap())?;
    let earlier = earlier.to_zoned_datetime(zone.clone());
    let later = later.to_zoned_datetime(zone.clone());
    let span = earlier.until((Unit::Month, &later))?;
    let time = i64::from(span.get_hours()) * 3600 + span.get_minutes() * 60 + span.get_seconds();
    Ok(i64::from(span.get_months()) + i64::from(span.get_days()) + time)
}

fn result(case: &str, lines: &[&str]) -> Result<i64, Error> {
    let new_york = TimeZone::get("America/New_York")?;
    let berlin = TimeZone::get("Europe/Berlin")?;
    match case {
        "convert" => lines.iter().map(|line| converted(line, &new_york)).sum(),
        "log" => lines.iter().map(|line| logged(line)).sum(),
        "schedule" => lines.iter().map(|line| scheduled(line, &new_york)).sum(),
        "header" => lines.iter().map(|line| headed(line, &berlin)).sum(),
        "invoice" => {
            let start = date(2000, 1, 1);
            lines.iter().map(|line| invoiced(line, start)).sum()
        }
        "age" => lines
            .windows(2)
            .map(|pair| aged(pair[0], pair[1], &new_york))
            .sum(),
        _ => panic!("unknown case {case}"),
    }
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let (case, rounds) = (args[1].as_str(), args[2].parse::<usize>().unwrap());
    let mut input = String::new();
    std::io::stdin().read_to_string(&mut input).unwrap();
    let lines: Vec<&str> = input.lines().collect();
    let total: i64 = (0..rounds)
        .map(|round| result(case, &lines[round..]).unwrap())
        .sum();
    println!("{total}");
}
