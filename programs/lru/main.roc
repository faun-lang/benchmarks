# Exercise a least-recently-used cache with random gets and puts.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $keys = Dict.empty()
	var $entries = [{ key: 0.U64, value: 0.U64, prev: 0.U64, next: 0.U64 }]
	var $state = 0.U64
	var $hits = 0.U64
	var $sum = 0.U64
	for i in 0..<n {
		$state = step($state)
		match $keys.get(key_of($state)) {
			Ok(index) => {
				entry = $entries.get(index)?
				$hits = $hits + 1
				$sum = $sum + entry.value
				$entries = push_front(unlink($entries, entry)?, index, entry.key, entry.value)?
			}
			Err(_) => {}
		}

		$state = step($state)
		key = key_of($state)
		slot = match $keys.get(key) {
			Ok(index) => {
				entry = $entries.get(index)?
				$entries = unlink($entries, entry)?
				index
			}
			Err(_) => {
				if $entries.len() > 32768 {
					last = $entries.get(0)?.prev
					old = $entries.get(last)?
					$entries = unlink($entries, old)?
					$keys = $keys.remove(old.key).insert(key, last)
					last
				} else {
					fresh = $entries.len()
					$keys = $keys.insert(key, fresh)
					fresh
				}
			}
		}
		$entries = push_front($entries, slot, key, i)?
	}
	Stdout.line!("${$hits.to_str()} ${(n - $hits).to_str()} ${$sum.to_str()}")
}

step : U64 -> U64
step = |state| state.times_wrap(6364136223846793005).plus_wrap(1442695040888963407)

key_of : U64 -> U64
key_of = |state| state.shr_wrap(32) % 65536

Entry : { key : U64, value : U64, prev : U64, next : U64 }

unlink : List(Entry), Entry -> Try(List(Entry), [OutOfBounds])
unlink = |entries, entry| {
	left = entries.update(entry.prev, |e| { ..e, next: entry.next })?
	left.update(entry.next, |e| { ..e, prev: entry.prev })
}

push_front : List(Entry), U64, U64, U64 -> Try(List(Entry), [OutOfBounds])
push_front = |entries, index, key, value| {
	first = entries.get(0)?.next
	entry = { key, value, prev: 0, next: first }
	items = if index == entries.len() {
		entries.append(entry)
	} else {
		entries.set(index, entry)?
	}
	linked = items.update(first, |e| { ..e, prev: index })?
	linked.update(0, |e| { ..e, next: index })
}
