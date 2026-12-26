# Find the pages that sent the most bytes.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	var $pages = Dict.empty()
	var $errors = 0.U64
	var $bad = 0.U64
	for! line in Stdin.lines() {
		match parse(line?) {
			Err(_) => {
				$bad = $bad + 1
			}
			Ok({ path, status, bytes }) => {
				if status >= 500 {
					$errors = $errors + 1
				}
				$pages = $pages.update(
					path,
					|old| {
						p = old.ok_or({ bytes: 0.U64, requests: 0.U64 })
						Ok({ bytes: p.bytes + bytes, requests: p.requests + 1 })
					},
				)
			}
		}
	}
	Stdout.line!("${$pages.len().to_str()} pages, ${$errors.to_str()} errors, ${$bad.to_str()} unreadable lines")?
	pages = $pages.to_list().sort_with(
		|(a, x), (b, y)| if x.bytes == y.bytes {
			alphabetical(a, b)
		} else {
			y.bytes.order_relative_to(x.bytes)
		},
	)
	for (path, p) in pages.take_first(10) {
		Stdout.line!("${p.bytes.to_str()}\t${p.requests.to_str()}\t${path}")?
	}
	Ok({})
}

parse = |line| match Str.split_on(line, "\"") {
	[_, request, result] => match (request.split_on(" "), result.trim().split_on(" ")) {
		([_, path, _], [code, size]) => {
			status = U64.from_str(code)?
			bytes = if size == "-" {
				0
			} else {
				U64.from_str(size)?
			}
			Ok({ path, status, bytes })
		}
		_ => Err(Malformed)
	}
	_ => Err(Malformed)
}

alphabetical : Str, Str -> [Before, Same, After]
alphabetical = |a, b| {
	left = a.to_utf8()
	right = b.to_utf8()
	for i in 0..<left.len().min(right.len()) {
		x = left.get(i).ok_or(0)
		y = right.get(i).ok_or(0)
		if x != y {
			return x.order_relative_to(y)
		}
	}
	left.len().order_relative_to(right.len())
}
