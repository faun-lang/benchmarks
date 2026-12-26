# Round-trip player records through a text save file in memory.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $seed = 0.U64
	var $initial = List.with_capacity(n)
	for _ in 0..<n {
		(s, r) = next($seed)
		$seed = s
		var $letters = []
		for _ in 0..<(3 + r % 8) {
			(t, x) = next($seed)
			$seed = t
			$letters = $letters.append('a' + (x % 26).to_u8_wrap())
		}
		name = Str.from_utf8($letters)?
		$initial = $initial.append({ name, level: 1, gold: 100, x: 0, y: 0, items: [] })
	}
	var $text = save($initial)
	for _ in 0..<20 {
		var $players = $text.split_on("\n").drop_last(1).map_try(parse)?
		for _ in 0..<n {
			(s, r) = next($seed)
			at = r % n
			(t, updated) = change(s, $players.get(at)?)
			$seed = t
			$players = $players.set(at, updated)?
		}
		$text = save($players)
	}
	hash = $text.to_utf8().fold(0xcbf29ce484222325.U64, |h, b| h.bitwise_xor(b.to_u64()).times_wrap(0x100000001b3))
	Stdout.line!("bytes ${$text.count_utf8_bytes().to_str()}\nhash ${hash.to_str()}")
}

Player : { name : Str, level : I64, gold : I64, x : I64, y : I64, items : List(Str) }

save : List(Player) -> Str
save = |players| Str.join_with(
	players.map(
		|p| {
			items = Str.join_with(p.items, ",")
			"${p.name} ${p.level.to_str()} ${p.gold.to_str()} ${p.x.to_str()} ${p.y.to_str()} ${items}\n"
		},
	),
	"",
)

parse : Str -> Try(Player, [Malformed, BadNumStr])
parse = |line| match line.split_on(" ") {
	[name, level, gold, x, y, owned] => {
		items = if owned.is_empty() {
			[]
		} else {
			owned.split_on(",")
		}
		Ok({ name, level: I64.from_str(level)?, gold: I64.from_str(gold)?, x: I64.from_str(x)?, y: I64.from_str(y)?, items })
	}
	_ => Err(Malformed)
}

names = ["sword", "shield", "bow", "arrow", "potion", "scroll", "ring", "amulet", "helmet", "boots", "gloves", "cloak", "lantern", "rope", "map", "key"]

change : U64, Player -> (U64, Player)
change = |seed, p| {
	(s, k) = next(seed)
	match k % 5 {
		0 => {
			(t, a) = next(s)
			(u, b) = next(t)
			(u, { ..p, x: p.x + (a % 21).to_i64_wrap() - 10, y: p.y + (b % 21).to_i64_wrap() - 10 })
		}
		1 => {
			(t, a) = next(s)
			(t, { ..p, gold: p.gold + (a % 1000).to_i64_wrap() - 400 })
		}
		2 => {
			(t, a) = next(s)
			(t, { ..p, items: p.items.append(names.get(a % 16).ok_or("")) })
		}
		3 => (s, { ..p, items: p.items.drop_first(1) })
		_ => (s, { ..p, level: p.level + 1 })
	}
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
