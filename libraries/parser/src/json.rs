//! JSON, each value chosen by what comes first.

use winnow::ascii::{float, multispace0};
use winnow::combinator::{
    alt, cut_err, delimited, preceded, repeat, separated, separated_pair, terminated,
};
use winnow::error::{ContextError, ErrMode, StrContext, StrContextValue};
use winnow::prelude::*;
use winnow::token::take_while;

type Failure = ErrMode<ContextError>;

#[derive(Clone)]
pub enum Json {
    Null,
    Bool(#[allow(dead_code)] bool),
    Number(f64),
    Text(String),
    Array(Vec<Json>),
    Object(Vec<(String, Json)>),
}

#[derive(Default)]
pub struct Totals {
    pub values: usize,
    pub bytes: usize,
    pub sum: f64,
}

impl Totals {
    /// Counts a value and everything in it: the bytes of each string and name,
    /// and each number.
    pub fn add(&mut self, json: &Json) {
        self.values += 1;
        match json {
            Json::Number(number) => self.sum += number,
            Json::Text(text) => self.bytes += text.len(),
            Json::Array(items) => items.iter().for_each(|item| self.add(item)),
            Json::Object(members) => {
                for (name, item) in members {
                    self.bytes += name.len();
                    self.add(item);
                }
            }
            Json::Null | Json::Bool(_) => {}
        }
    }
}

fn expected(name: &'static str) -> StrContext {
    StrContext::Expected(StrContextValue::Description(name))
}

fn symbol<'a>(text: &'static str) -> impl Parser<&'a str, (), Failure> {
    terminated(text, multispace0)
        .void()
        .context(StrContext::Expected(StrContextValue::StringLiteral(text)))
}

fn value(input: &mut &str) -> Result<Json, Failure> {
    terminated(
        alt((
            "null".value(Json::Null),
            "true".value(Json::Bool(true)),
            "false".value(Json::Bool(false)),
            float.map(Json::Number).context(expected("a number")),
            string.map(Json::Text),
            array.map(Json::Array),
            object.map(Json::Object),
        )),
        multispace0,
    )
    .parse_next(input)
}

fn array(input: &mut &str) -> Result<Vec<Json>, Failure> {
    delimited(
        symbol("["),
        separated(0.., value, symbol(",")),
        cut_err("]"),
    )
    .parse_next(input)
}

fn object(input: &mut &str) -> Result<Vec<(String, Json)>, Failure> {
    delimited(
        symbol("{"),
        separated(0.., member, symbol(",")),
        cut_err("}"),
    )
    .parse_next(input)
}

fn member(input: &mut &str) -> Result<(String, Json), Failure> {
    separated_pair(
        terminated(string, multispace0),
        cut_err(symbol(":")),
        cut_err(value),
    )
    .parse_next(input)
}

fn string(input: &mut &str) -> Result<String, Failure> {
    preceded(
        '"'.context(expected("a string")),
        cut_err(terminated(
            repeat(0.., alt((plain, escape))).fold(String::new, |mut text, piece| {
                text.push_str(piece);
                text
            }),
            '"',
        )),
    )
    .parse_next(input)
}

fn plain<'a>(input: &mut &'a str) -> Result<&'a str, Failure> {
    take_while(1.., |c: char| c >= ' ' && c != '"' && c != '\\')
        .context(expected("a character"))
        .parse_next(input)
}

fn escape<'a>(input: &mut &'a str) -> Result<&'a str, Failure> {
    preceded(
        '\\',
        cut_err(alt((
            "\"".value("\""),
            "\\".value("\\"),
            "/".value("/"),
            "n".value("\n"),
            "r".value("\r"),
            "t".value("\t"),
        ))),
    )
    .parse_next(input)
}

pub fn document(text: &str) -> Result<Json, String> {
    preceded(multispace0, value)
        .parse(text)
        .map_err(|error| error.to_string())
}
