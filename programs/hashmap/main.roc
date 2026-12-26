# Probe a growing hash table with tombstones.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $table = empty(16)
	for k in 0..<n {
		$table = put($table, k, 2 * k)?
	}
	var $key = 0.U64
	while $key < n {
		index = find($table.slots, $key)
		$table = { slots: $table.slots.set(index, Deleted)?, used: $table.used }
		$key = $key + 2
	}
	for k in n..<(n + n // 2) {
		$table = put($table, k, 2 * k)?
	}
	var $count = 0.U64
	var $sum = 0.U64
	for k in 0..<(n + n // 2) {
		match $table.slots.get(find($table.slots, k))? {
			Full(_, v) => {
				$count = $count + 1
				$sum = $sum + v
			}
			_ => {}
		}
	}
	Stdout.line!("${$count.to_str()} ${$sum.to_str()}")
}

Slot : [Empty, Deleted, Full(U64, U64)]

Table : { slots : List(Slot), used : U64 }

empty : U64 -> Table
empty = |capacity| { slots: List.repeat(Empty, capacity), used: 0 }

find : List(Slot), U64 -> U64
find = |slots, key| {
	mask = slots.len() - 1
	var $i = mix(key).bitwise_and(mask)
	while True {
		match slots.get($i).ok_or(Empty) {
			Empty => {
				break
			}
			Full(k, _) => if k == key {
				break
			}
			Deleted => {}
		}
		$i = ($i + 1).bitwise_and(mask)
	}
	$i
}

put : Table, U64, U64 -> Try(Table, [OutOfBounds])
put = |table, key, value| {
	var $t = table
	if table.used * 10 >= table.slots.len() * 7 {
		$t = empty(table.slots.len() * 2)
		for slot in table.slots {
			match slot {
				Full(k, v) => {
					$t = put($t, k, v)?
				}
				_ => {}
			}
		}
	}
	i = find($t.slots, key)
	used = if $t.slots.get(i)? == Empty {
		$t.used + 1
	} else {
		$t.used
	}
	Ok({ slots: $t.slots.set(i, Full(key, value))?, used })
}

mix : U64 -> U64
mix = |i| {
	z = i
	a = z.bitwise_xor(z.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	b.bitwise_xor(b.shr_wrap(31))
}
