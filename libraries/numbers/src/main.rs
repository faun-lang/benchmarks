//! Numbers: exact decimals and fractions with the bigdecimal and num-rational
//! crates.

use std::error::Error;
use std::num::NonZeroU64;

use bigdecimal::RoundingMode::{Down, HalfEven};
use bigdecimal::{BigDecimal, Context};
use num_bigint::BigInt;
use num_rational::BigRational;
use num_traits::{One, Zero};

type Outcome<T> = Result<T, Box<dyn Error>>;

fn line_total(line: &str, round: u64) -> Outcome<BigDecimal> {
    let mut words = line.split_whitespace();
    let mut next = || -> Outcome<BigDecimal> { Ok(words.next().ok_or("a short line")?.parse()?) };
    let net = next()? * next()?;
    let tax = &net * next()?;
    let total = (net + tax).with_scale_round(2, HalfEven);
    Ok(total + BigDecimal::new(round.into(), 2))
}

fn converted(line: &str, round: u64) -> Outcome<BigDecimal> {
    let (amount, rate) = line.split_once(' ').ok_or("a short line")?;
    let amount = amount.parse::<BigDecimal>()? + BigDecimal::from(round);
    let rate: BigDecimal = rate.parse()?;
    Ok((amount / rate).with_scale_round(2, HalfEven))
}

fn sum_lines(
    text: &str,
    rounds: u64,
    value: fn(&str, u64) -> Outcome<BigDecimal>,
) -> Outcome<String> {
    let mut total = BigDecimal::zero();
    for round in 0..rounds {
        for line in text.lines() {
            total += value(line, round)?;
        }
    }
    Ok(total.normalized().to_plain_string())
}

fn long_text(text: &str, rounds: u64) -> Outcome<String> {
    let (mut bytes, mut last) = (0, 0);
    for round in 0..rounds {
        for line in text.lines() {
            let (first, second) = line.split_once(' ').ok_or("a short line")?;
            let sum = first.parse::<BigDecimal>()? + second.parse::<BigDecimal>()?;
            let sum = (sum + BigDecimal::from(round)).normalized();
            let written = sum.to_plain_string();
            bytes += written.len();
            last += u64::from(*written.as_bytes().last().ok_or("no digits")?);
        }
    }
    Ok(format!("{bytes} {last}"))
}

fn pi(places: i64) -> Outcome<BigDecimal> {
    let kept = places + 10;
    let digits = NonZeroU64::new(kept.unsigned_abs() + 2).ok_or("no digits")?;
    let context = Context::new(digits, HalfEven);
    let root = |number: &BigDecimal| -> Outcome<BigDecimal> {
        let root = number.sqrt_with_context(&context).ok_or("a negative")?;
        Ok(root.with_scale_round(kept, HalfEven))
    };
    let half = BigDecimal::new(5.into(), 1);
    let near = BigDecimal::new(1.into(), kept - 5);
    let mut a = BigDecimal::one();
    let mut b = root(&half)?;
    let mut t = BigDecimal::new(25.into(), 2);
    let mut p = BigDecimal::one();
    while (&a - &b).abs() > near {
        let mean = ((&a + &b) * &half).with_scale_round(kept, HalfEven);
        b = root(&(&a * &b))?;
        t = (&t - &p * (&a - &mean).square()).with_scale_round(kept, HalfEven);
        a = mean;
        p = &p + &p;
    }
    let divisor = t * BigDecimal::from(4);
    let quotient = (a + b).square() * divisor.inverse_with_context(&context);
    Ok(quotient.with_scale_round(places, Down))
}

fn last_pi(text: &str, rounds: u64) -> Outcome<String> {
    let places: i64 = text.trim().parse()?;
    let mut last = BigDecimal::zero();
    for round in 0..rounds {
        last = pi(places + i64::try_from(round)?)?;
    }
    Ok(last.normalized().to_plain_string())
}

fn last_harmonic(text: &str, rounds: u64) -> Outcome<String> {
    let count: u64 = text.trim().parse()?;
    let mut last = BigRational::zero();
    for round in 0..rounds {
        last = (round + 1..=round + count)
            .map(|n| BigRational::new(BigInt::one(), n.into()))
            .sum();
    }
    Ok(last.to_string().len().to_string())
}

fn main() -> Outcome<()> {
    let mut arguments = std::env::args().skip(1);
    let case = arguments.next().ok_or("no case")?;
    let rounds = arguments.next().ok_or("no rounds")?.parse()?;
    let text = std::io::read_to_string(std::io::stdin())?;
    let result = match case.as_str() {
        "ledger" => sum_lines(&text, rounds, line_total)?,
        "convert" => sum_lines(&text, rounds, converted)?,
        "long-text" => long_text(&text, rounds)?,
        "pi-1000" | "pi-10000" => last_pi(&text, rounds)?,
        "harmonic" => last_harmonic(&text, rounds)?,
        _ => return Err("unknown case".into()),
    };
    println!("{result}");
    Ok(())
}
