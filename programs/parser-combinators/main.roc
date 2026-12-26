# Combine small parsers to evaluate expressions with local bindings.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	var $lines = 0.U64
	var $wrong = 0.U64
	var $total = 0.I64
	for! item in Stdin.lines() {
		$lines = $lines + 1
		input = { rest: item?.to_utf8(), bindings: Dict.empty() }
		match right(many(definition), left(expression, end))(input) {
			Ok((value, _)) => {
				$total = $total.plus_wrap(value)
			}
			Err(_) => {
				$wrong = $wrong + 1
			}
		}
	}
	Stdout.line!("lines ${$lines.to_str()}\nwrong ${$wrong.to_str()}\ntotal ${$total.to_str()}")
}

Input : { rest : List(U8), bindings : Dict(Str, I64) }

Parsed(a) : Try((a, Input), [NoMatch])

skip : Input -> List(U8)
skip = |input| input.rest.drop_first(input.rest.keep_while(|c| c == ' ').len())

token = |text| |input| {
	bytes = Str.to_utf8(text)
	rest = skip(input)
	if rest.starts_with(bytes) {
		Ok(({}, { ..input, rest: rest.drop_first(bytes.len()) }))
	} else {
		Err(NoMatch)
	}
}

word = |predicate| |input| {
	rest = skip(input)
	prefix = rest.keep_while(predicate)
	if prefix.is_empty() {
		return Err(NoMatch)
	}
	Ok((Str.from_utf8(prefix).ok_or(""), { ..input, rest: rest.drop_first(prefix.len()) }))
}

name : Input -> Parsed(Str)
name = |input| word(|c| c >= 'a' and c <= 'z')(input)

number : Input -> Parsed(I64)
number = |input| {
	(digits, rest) = word(|c| c >= '0' and c <= '9')(input)?
	Ok((I64.from_str(digits).map_err(|_| NoMatch)?, rest))
}

variable : Input -> Parsed(I64)
variable = |input| {
	(key, rest) = name(input)?
	Ok((input.bindings.get(key).map_err(|_| NoMatch)?, rest))
}

end : Input -> Parsed({})
end = |input| if skip(input).is_empty() {
	Ok(({}, input))
} else {
	Err(NoMatch)
}

transform = |parser, f| |input| {
	(x, rest) = parser(input)?
	Ok((f(x), rest))
}

both = |a, b| |input| {
	(x, next) = a(input)?
	(y, rest) = b(next)?
	Ok(((x, y), rest))
}

left = |a, b| transform(both(a, b), |(x, _)| x)

right = |a, b| transform(both(a, b), |(_, y)| y)

choice = |a, b| |input| match a(input) {
	Ok(result) => Ok(result)
	Err(_) => b(input)
}

many = |parser| |input| {
	var $rest = input
	var $items = []
	while True {
		match parser($rest) {
			Err(_) => {
				break
			}
			Ok((x, next)) => {
				$rest = next
				$items = $items.append(x)
			}
		}
	}
	Ok(($items, $rest))
}

chain = |operand, operator| |input| {
	(x, next) = operand(input)?
	(pairs, rest) = many(both(operator, operand))(next)?
	Ok((pairs.fold(x, |value, (op, y)| op(value, y)), rest))
}

expression : Input -> Parsed(I64)
expression = |input| {
	plus = transform(token("+"), |_| I64.plus_wrap)
	minus = transform(token("-"), |_| I64.minus_wrap)
	chain(term, choice(plus, minus))(input)
}

term : Input -> Parsed(I64)
term = |input| chain(factor, transform(token("*"), |_| I64.times_wrap))(input)

factor : Input -> Parsed(I64)
factor = |input| {
	nested = right(token("("), left(expression, token(")")))
	choice(number, choice(variable, nested))(input)
}

definition : Input -> Parsed(I64)
definition = |input| {
	key = right(token("let"), name)
	value = right(token("="), left(expression, token(";")))
	((k, v), rest) = both(key, value)(input)?
	Ok((v, { ..rest, bindings: rest.bindings.insert(k, v) }))
}
