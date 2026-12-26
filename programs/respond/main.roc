# Build a response, serialize it as JSON and update a running hash.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $state = 0.U64
	var $bytes = 0.U64
	var $hash = 0xcbf29ce484222325.U64
	for _ in 0..<n {
		(s, response) = generate($state)
		$state = s
		text = encode(response)
		$bytes = $bytes + text.count_utf8_bytes()
		for b in text.iter_utf8() {
			$hash = $hash.bitwise_xor(b.to_u64()).times_wrap(0x100000001b3)
		}
	}
	Stdout.line!("${$bytes.to_str()}\n${$hash.to_str()}")
}

Item : { sku : Str, qty : U64, price : U64 }

Response : { id : U64, user : Str, items : List(Item) }

generate : U64 -> (U64, Response)
generate = |seed| {
	(a, id) = next(seed)
	(b, length) = next(a)
	(c, user) = text(b, 3 + length % 8, "abcdefghijklmnopqrstuvwxyz\"\\".to_utf8())
	(d, count) = next(c)
	var $state = d
	var $items = []
	for _ in 0..<(1 + count % 8) {
		(s, r) = next($state)
		(t, sku) = text(s, 4 + r % 5, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789".to_utf8())
		(u, q) = next(t)
		(v, p) = next(u)
		$state = v
		$items = $items.append({ sku, qty: 1 + q % 5, price: 100 + p % 99900 })
	}
	($state, { id: id % 1000000, user, items: $items })
}

text : U64, U64, List(U8) -> (U64, Str)
text = |seed, length, alphabet| {
	var $state = seed
	var $chars = []
	for _ in 0..<length {
		(s, r) = next($state)
		$state = s
		$chars = $chars.append(alphabet.get(r % alphabet.len()).ok_or(0))
	}
	($state, Str.from_utf8($chars).ok_or(""))
}

encode : Response -> Str
encode = |{ id, user, items }| {
	rows = items.map(|i| "{\"sku\":${Json.to_str(i.sku)},\"qty\":${i.qty.to_str()},\"price\":${i.price.to_str()}}")
	joined = Str.join_with(rows, ",")
	total = items.map(|i| i.qty * i.price).sum()
	"{\"id\":${id.to_str()},\"user\":${Json.to_str(user)},\"items\":[${joined}],\"total\":${total.to_str()}}"
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
