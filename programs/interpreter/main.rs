// Interpreter: parse a small Lisp into trees, and walk them to run it.

use std::io;
use std::iter::Peekable;
use std::vec::IntoIter;

enum Expr {
    Number(u64),
    Argument(usize),
    If(Box<[Expr; 3]>),
    Binary(Operator, Box<[Expr; 2]>),
    Call(usize, Vec<Expr>),
}

#[derive(Clone, Copy)]
enum Operator {
    Add,
    Subtract,
    Multiply,
    Remainder,
    Less,
}

struct Parser {
    tokens: Peekable<IntoIter<String>>,
    functions: Vec<String>,
}

impl Parser {
    fn new(source: &str) -> Parser {
        let spaced = source.replace('(', " ( ").replace(')', " ) ");
        let tokens: Vec<String> = spaced.split_whitespace().map(String::from).collect();
        Parser {
            tokens: tokens.into_iter().peekable(),
            functions: Vec::new(),
        }
    }

    fn next(&mut self) -> String {
        self.tokens.next().expect("unexpected end")
    }

    fn expect(&mut self, wanted: &str) {
        let token = self.next();
        assert!(token == wanted, "unexpected token: {token}");
    }

    /// The bodies of every function defined, in order.
    fn program(&mut self) -> Vec<Expr> {
        let mut bodies = Vec::new();
        while self.tokens.peek().is_some() {
            bodies.push(self.definition());
        }
        bodies
    }

    fn definition(&mut self) -> Expr {
        self.expect("(");
        self.expect("def");
        let name = self.next();
        self.functions.push(name);
        self.expect("(");
        let mut parameters = Vec::new();
        loop {
            match self.next() {
                token if token == ")" => break,
                name => parameters.push(name),
            }
        }
        let body = self.expr(&parameters);
        self.expect(")");
        body
    }

    fn expr(&mut self, parameters: &[String]) -> Expr {
        let token = self.next();
        if token != "(" {
            return match token.parse() {
                Ok(number) => Expr::Number(number),
                Err(_) => Expr::Argument(find(parameters, &token)),
            };
        }
        let head = self.next();
        let mut parts = Vec::new();
        while self.tokens.peek().is_some_and(|token| token != ")") {
            parts.push(self.expr(parameters));
        }
        self.expect(")");
        let operator = match head.as_str() {
            "if" => return Expr::If(operands(parts)),
            "+" => Operator::Add,
            "-" => Operator::Subtract,
            "*" => Operator::Multiply,
            "%" => Operator::Remainder,
            "<" => Operator::Less,
            name => return Expr::Call(find(&self.functions, name), parts),
        };
        Expr::Binary(operator, operands(parts))
    }
}

fn find(names: &[String], name: &str) -> usize {
    names
        .iter()
        .position(|known| known == name)
        .unwrap_or_else(|| panic!("unknown name: {name}"))
}

fn operands<const N: usize>(parts: Vec<Expr>) -> Box<[Expr; N]> {
    match parts.try_into() {
        Ok(operands) => Box::new(operands),
        Err(_) => panic!("wrong number of operands"),
    }
}

fn evaluate(expr: &Expr, arguments: &[u64], bodies: &[Expr]) -> u64 {
    match expr {
        Expr::Number(number) => *number,
        Expr::Argument(index) => arguments[*index],
        Expr::If(parts) => {
            let [condition, then, otherwise] = &**parts;
            if evaluate(condition, arguments, bodies) != 0 {
                evaluate(then, arguments, bodies)
            } else {
                evaluate(otherwise, arguments, bodies)
            }
        }
        Expr::Binary(operator, operands) => {
            let a = evaluate(&operands[0], arguments, bodies);
            let b = evaluate(&operands[1], arguments, bodies);
            match operator {
                Operator::Add => a.wrapping_add(b),
                Operator::Subtract => a.wrapping_sub(b),
                Operator::Multiply => a.wrapping_mul(b),
                Operator::Remainder => a % b,
                Operator::Less => u64::from(a < b),
            }
        }
        Expr::Call(function, parts) => {
            let values: Vec<u64> = parts
                .iter()
                .map(|part| evaluate(part, arguments, bodies))
                .collect();
            evaluate(&bodies[*function], &values, bodies)
        }
    }
}

fn main() -> io::Result<()> {
    let n: u64 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .expect("usage: interpreter N < PROGRAM");
    let source = io::read_to_string(io::stdin())?;
    let bodies = Parser::new(&source).program();
    let main = bodies.last().expect("no functions");
    println!("{}", evaluate(main, &[n], &bodies));
    Ok(())
}
