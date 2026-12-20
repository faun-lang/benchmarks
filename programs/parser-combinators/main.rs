// Parser combinators: work out lines of arithmetic with a parser built from combinators.

use std::io::{self, BufRead};

struct Input<'a> {
    rest: &'a str,
    bindings: Vec<(&'a str, i64)>,
}

struct Mark<'a> {
    rest: &'a str,
    bound: usize,
}

impl<'a> Input<'a> {
    fn mark(&self) -> Mark<'a> {
        Mark {
            rest: self.rest,
            bound: self.bindings.len(),
        }
    }

    fn reset(&mut self, mark: Mark<'a>) {
        self.rest = mark.rest;
        self.bindings.truncate(mark.bound);
    }

    fn skip_spaces(&mut self) {
        self.rest = self.rest.trim_start_matches(' ');
    }
}

// A parser takes what it matches from the start of the input and returns
// its value, or `None` if it fails.
trait Parser<'a, T>: Fn(&mut Input<'a>) -> Option<T> {}
impl<'a, T, F: Fn(&mut Input<'a>) -> Option<T>> Parser<'a, T> for F {}

fn token<'a>(word: &'static str) -> impl Parser<'a, &'a str> {
    move |input: &mut Input<'a>| {
        input.skip_spaces();
        let (found, rest) = input.rest.split_at_checked(word.len())?;
        if found != word {
            return None;
        }
        input.rest = rest;
        Some(found)
    }
}

fn span<'a>(test: fn(char) -> bool) -> impl Parser<'a, &'a str> {
    move |input: &mut Input<'a>| {
        input.skip_spaces();
        let length = input.rest.find(|c| !test(c)).unwrap_or(input.rest.len());
        if length == 0 {
            return None;
        }
        let (found, rest) = input.rest.split_at(length);
        input.rest = rest;
        Some(found)
    }
}

fn number<'a>() -> impl Parser<'a, i64> {
    let digits = span(|c| c.is_ascii_digit());
    move |input: &mut Input<'a>| digits(input)?.parse().ok()
}

fn name<'a>() -> impl Parser<'a, &'a str> {
    span(|c| c.is_ascii_lowercase())
}

// One parser then another, keeping the first's result, the second's, or both.
fn left<'a, A, B>(first: impl Parser<'a, A>, second: impl Parser<'a, B>) -> impl Parser<'a, A> {
    move |input: &mut Input<'a>| {
        let value = first(input)?;
        second(input)?;
        Some(value)
    }
}

fn right<'a, A, B>(first: impl Parser<'a, A>, second: impl Parser<'a, B>) -> impl Parser<'a, B> {
    move |input: &mut Input<'a>| {
        first(input)?;
        second(input)
    }
}

fn pair<'a, A, B>(
    first: impl Parser<'a, A>,
    second: impl Parser<'a, B>,
) -> impl Parser<'a, (A, B)> {
    move |input: &mut Input<'a>| Some((first(input)?, second(input)?))
}

fn choice<'a, T>(first: impl Parser<'a, T>, second: impl Parser<'a, T>) -> impl Parser<'a, T> {
    move |input: &mut Input<'a>| {
        let start = input.mark();
        first(input).or_else(|| {
            input.reset(start);
            second(input)
        })
    }
}

fn many<'a, T>(repeated: impl Parser<'a, T>) -> impl Parser<'a, Vec<T>> {
    move |input: &mut Input<'a>| {
        let mut values = Vec::new();
        let mut start = input.mark();
        while let Some(value) = repeated(input) {
            values.push(value);
            start = input.mark();
        }
        input.reset(start);
        Some(values)
    }
}

fn map<'a, A, B>(mapped: impl Parser<'a, A>, function: impl Fn(A) -> B) -> impl Parser<'a, B> {
    move |input: &mut Input<'a>| mapped(input).map(&function)
}

type Operation = fn(i64, i64) -> i64;

// One or more operands with an operator between each two, worked out from
// the left, as Parsec's `chainl1`.
fn chain<'a>(
    operand: impl Parser<'a, i64>,
    operation: impl Parser<'a, Operation>,
) -> impl Parser<'a, i64> {
    move |input: &mut Input<'a>| {
        let mut value = operand(input)?;
        loop {
            let start = input.mark();
            let Some((apply, next)) = pair(&operation, &operand)(input) else {
                input.reset(start);
                return Some(value);
            };
            value = apply(value, next);
        }
    }
}

// The value bound to the name `name` parses.
fn lookup<'a>(name: impl Parser<'a, &'a str>) -> impl Parser<'a, i64> {
    move |input: &mut Input<'a>| {
        let found = name(input)?;
        let (_, value) = input
            .bindings
            .iter()
            .rev()
            .find(|(bound, _)| *bound == found)?;
        Some(*value)
    }
}

fn operation<'a>(symbol: &'static str, function: Operation) -> impl Parser<'a, Operation> {
    map(token(symbol), move |_| function)
}

fn factor(input: &mut Input) -> Option<i64> {
    choice(
        number(),
        choice(
            lookup(name()),
            right(token("("), left(expression, token(")"))),
        ),
    )(input)
}

fn term(input: &mut Input) -> Option<i64> {
    chain(factor, operation("*", i64::wrapping_mul))(input)
}

fn expression(input: &mut Input) -> Option<i64> {
    chain(
        term,
        choice(
            operation("+", i64::wrapping_add),
            operation("-", i64::wrapping_sub),
        ),
    )(input)
}

// Binds a name to its value for the rest of the line.
fn definition(input: &mut Input) -> Option<i64> {
    let (name, value) = left(
        pair(right(token("let"), name()), right(token("="), expression)),
        token(";"),
    )(input)?;
    input.bindings.push((name, value));
    Some(value)
}

fn end(input: &mut Input) -> Option<()> {
    input.skip_spaces();
    input.rest.is_empty().then_some(())
}

fn line(input: &mut Input) -> Option<i64> {
    right(many(definition), left(expression, end))(input)
}

fn main() -> io::Result<()> {
    let (mut lines, mut wrong, mut total) = (0, 0, 0i64);
    for text in io::stdin().lock().lines() {
        let text = text?;
        let mut input = Input {
            rest: &text,
            bindings: Vec::new(),
        };
        lines += 1;
        match line(&mut input) {
            Some(value) => total = total.wrapping_add(value),
            None => wrong += 1,
        }
    }
    println!("lines {lines}\nwrong {wrong}\ntotal {total}");
    Ok(())
}
