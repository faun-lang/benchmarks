# Parse a JSON document into ordered trees and count their contents.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	document = Str.from_utf8(Stdin.read_to_end!()?)?
	var $totals = { values: 0.U64, bytes: 0.U64, sum: 0.I64 }
	for r in 0..<n {
		text = "[${r.to_str()},${document}]".to_utf8()
		(tree, end) = parse(text, 0)?
		if skip(text, end) != text.len() {
			return Err(Malformed)
		}
		$totals = add($totals, tree)
	}
	Stdout.line!("${$totals.values.to_str()} ${$totals.bytes.to_str()} ${$totals.sum.to_str()}")
}

Value := [Null, Boolean(Bool), Number(I64), Text(Str), Array(List(Value)), Object(List((Str, Value)))]

Parsed(a) : Try((a, U64), [Malformed])

skip : List(U8), U64 -> U64
skip = |text, start| {
	var $i = start
	while $i < text.len() {
		match text.get($i).ok_or(0) {
			32 | 9 | 10 | 13 => {
				$i = $i + 1
			}
			_ => {
				break
			}
		}
	}
	$i
}

string : List(U8), U64 -> Parsed(Str)
string = |text, start| {
	if text.get(start) != Ok('"') {
		return Err(Malformed)
	}
	var $i = start + 1
	var $bytes = []
	while $i < text.len() {
		c = text.get($i).ok_or(0)
		if c == '"' {
			return Ok((Str.from_utf8($bytes).map_err(|_| Malformed)?, $i + 1))
		}
		if c < 32 or c == 92 {
			return Err(Malformed)
		}
		$bytes = $bytes.append(c)
		$i = $i + 1
	}
	Err(Malformed)
}

number : List(U8), U64 -> Parsed(Value)
number = |text, start| {
	digits = if text.get(start) == Ok('-') {
		start + 1
	} else {
		start
	}
	var $i = digits
	while $i < text.len() {
		c = text.get($i).ok_or(0)
		if c < '0' or c > '9' {
			break
		}
		$i = $i + 1
	}
	if $i == digits or ($i > digits + 1 and text.get(digits) == Ok('0')) {
		return Err(Malformed)
	}
	token = Str.from_utf8(text.sublist({ start, len: $i - start })).map_err(|_| Malformed)?
	Ok((Number(I64.from_str(token).map_err(|_| Malformed)?), $i))
}

parse : List(U8), U64 -> Parsed(Value)
parse = |text, start| {
	i = skip(text, start)
	match text.get(i).ok_or(0) {
		'[' => array(text, i + 1)
		'{' => object(text, i + 1)
		'"' => {
			(value, end) = string(text, i)?
			Ok((Text(value), end))
		}
		't' => literal(text, i, "true", Boolean(True))
		'f' => literal(text, i, "false", Boolean(False))
		'n' => literal(text, i, "null", Null)
		_ => number(text, i)
	}
}

literal : List(U8), U64, Str, Value -> Parsed(Value)
literal = |text, start, token, value| if text.drop_first(start).starts_with(token.to_utf8()) {
	Ok((value, start + token.count_utf8_bytes()))
} else {
	Err(Malformed)
}

array : List(U8), U64 -> Parsed(Value)
array = |text, start| {
	var $items = []
	var $i = skip(text, start)
	if text.get($i) == Ok(']') {
		return Ok((Array([]), $i + 1))
	}
	while True {
		(value, end) = parse(text, $i)?
		$items = $items.append(value)
		$i = skip(text, end)
		if text.get($i) == Ok(']') {
			break
		}
		if text.get($i) != Ok(',') {
			return Err(Malformed)
		}
		$i = $i + 1
	}
	Ok((Array($items), $i + 1))
}

object : List(U8), U64 -> Parsed(Value)
object = |text, start| {
	var $members = []
	var $i = skip(text, start)
	if text.get($i) == Ok('}') {
		return Ok((Object([]), $i + 1))
	}
	while True {
		(key, after) = string(text, $i)?
		colon = skip(text, after)
		if text.get(colon) != Ok(':') {
			return Err(Malformed)
		}
		(value, end) = parse(text, colon + 1)?
		$members = $members.append((key, value))
		$i = skip(text, end)
		if text.get($i) == Ok('}') {
			break
		}
		if text.get($i) != Ok(',') {
			return Err(Malformed)
		}
		$i = skip(text, $i + 1)
	}
	Ok((Object($members), $i + 1))
}

Totals : { values : U64, bytes : U64, sum : I64 }

add : Totals, Value -> Totals
add = |totals, value| {
	t = { ..totals, values: totals.values + 1 }
	match value {
		Number(x) => { ..t, sum: t.sum + x }
		Text(s) => { ..t, bytes: t.bytes + s.count_utf8_bytes() }
		Array(xs) => xs.fold(t, add)
		Object(pairs) => pairs.fold(t, |acc, (key, x)| add({ ..acc, bytes: acc.bytes + key.count_utf8_bytes() }, x))
		_ => t
	}
}
