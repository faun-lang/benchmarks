# Read Lisp definitions and evaluate their expression trees.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	source = Str.from_utf8(Stdin.read_to_end!()?)?
	tokens = source.replace_each("(", " ( ").replace_each(")", " ) ").replace_each("\n", " ").split_on(" ").drop_if(Str.is_empty)
	var $rest = tokens
	var $names = []
	var $bodies = []
	while !$rest.is_empty() {
		match $rest {
			["(", "def", name, "(", .. as tail] => {
				$names = $names.append(name)
				{ before, after } = tail.split_first(")")?
				(body, left) = parse(after, before, $names)?
				if left.first()? != ")" {
					return Err(Syntax)
				}
				$bodies = $bodies.append(body)
				$rest = left.drop_first(1)
			}
			_ => {
				return Err(Syntax)
			}
		}
	}
	result = eval($bodies.last()?, [n], $bodies)
	Stdout.line!(result.to_str())
}

Op : [Plus, Minus, Times, Mod, Less]

Expr := [Literal(U64), Parameter(U64), Binary(Op, Expr, Expr), If(Expr, Expr, Expr), Call(U64, List(Expr))]

parse : List(Str), List(Str), List(Str) -> Try((Expr, List(Str)), [Syntax, NotFound])
parse = |tokens, params, names| match tokens {
	["(", name, .. as tail] => {
		var $parts = []
		var $rest = tail
		while $rest.first() != Ok(")") {
			(expr, left) = parse($rest, params, names)?
			$parts = $parts.append(expr)
			$rest = left
		}
		expr = match (name, $parts) {
			("if", [c, a, b]) => If(c, a, b)
			("+", [a, b]) => Binary(Plus, a, b)
			("-", [a, b]) => Binary(Minus, a, b)
			("*", [a, b]) => Binary(Times, a, b)
			("%", [a, b]) => Binary(Mod, a, b)
			("<", [a, b]) => Binary(Less, a, b)
			_ => Call(names.find_first_index(|s| s == name)?, $parts)
		}
		Ok((expr, $rest.drop_first(1)))
	}
	[word, .. as rest] => match U64.from_str(word) {
		Ok(x) => Ok((Literal(x), rest))
		Err(_) => Ok((Parameter(params.find_first_index(|p| p == word)?), rest))
	}
	[] => Err(Syntax)
}

eval : Expr, List(U64), List(Expr) -> U64
eval = |expr, args, bodies| match expr {
	Literal(x) => x
	Parameter(i) => args.get(i).ok_or(0)
	If(c, a, b) => if eval(c, args, bodies) != 0 {
		eval(a, args, bodies)
	} else {
		eval(b, args, bodies)
	}
	Binary(op, a, b) => {
		x = eval(a, args, bodies)
		y = eval(b, args, bodies)
		match op {
			Plus => x.plus_wrap(y)
			Minus => x.minus_wrap(y)
			Times => x.times_wrap(y)
			Mod => x % y
			Less => if x < y {
				1
			} else {
				0
			}
		}
	}
	Call(index, parts) => {
		values = parts.map(|part| eval(part, args, bodies))
		eval(bodies.get(index).ok_or(Literal(0)), values, bodies)
	}
}
