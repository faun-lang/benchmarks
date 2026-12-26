# Generate a log of events and score it ten times.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $events = List.with_capacity(n)
	var $seed = 0.U64
	for _ in 0..<n {
		(s, event) = generate($seed)
		$seed = s
		$events = $events.append(event)
	}
	var $total = 0.I64
	for p in 0..<10.I64 {
		for event in $events {
			$total = $total + weight(event, p)
		}
	}
	Stdout.line!($total.to_str())
}

Event := [Move(I64, I64, I64), Say(I64, Str), Quit(I64, I64), Tick]

generate : U64 -> (U64, Event)
generate = |seed| {
	(s, r) = next(seed)
	kind = r % 8
	if kind == 7 {
		return (s, Tick)
	}
	(t, i) = next(s)
	id = (i % 100000).to_i64_wrap()
	(u, a) = next(t)
	if kind < 4 {
		(v, b) = next(u)
		(v, Move(id, (a % 201).to_i64_wrap() - 100, (b % 201).to_i64_wrap() - 100))
	} else if kind < 6 {
		var $state = u
		var $word = []
		for _ in 0..<(4 + a % 12) {
			(v, b) = next($state)
			$state = v
			$word = $word.append('a' + (b % 26).to_u8_wrap())
		}
		($state, Say(id, Str.from_utf8($word).ok_or("")))
	} else {
		(u, Quit(id, (a % 256).to_i64_wrap()))
	}
}

weight : Event, I64 -> I64
weight = |event, p| match event {
	Tick => 1
	Move(id, x, y) => id + p * x + y
	Say(id, word) => id + p * word.count_utf8_bytes().to_i64_wrap() + word.to_utf8().first().ok_or(0).to_i64()
	Quit(id, code) => id + p * code
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
