# Solve random 3-SAT formulas by backtracking with two watched literals.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $state = 0.U64
	var $yes = 0.U64
	var $decisions = 0.U64
	for _ in 0..<n {
		var $clauses = []
		var $watches = List.repeat([], 120)
		for i in 0..<256.U64 {
			var $clause = []
			while $clause.len() < 3 {
				(s, r) = next($state)
				$state = s
				variable = r % 60
				if !$clause.any(|lit| lit // 2 == variable) {
					$clause = $clause.append(2 * variable + r.shr_wrap(63))
				}
			}
			for lit in $clause.take_first(2) {
				$watches = $watches.update(lit, |ids| ids.append(i))?
			}
			$clauses = $clauses.append(($clause.get(0)?, $clause.get(1)?, $clause.get(2)?))
		}
		initial = { clauses: $clauses, watches: $watches, values: List.repeat(Free, 60), trail: [], decisions: 0 }
		(result, ok) = solve(initial, 0)?
		if ok {
			$yes = $yes + 1
		}
		$decisions = $decisions + result.decisions
	}
	Stdout.line!("${$yes.to_str()} ${(n - $yes).to_str()} ${$decisions.to_str()}")
}

Truth : [Free, Known(Bool)]

Solver : { clauses : List((U64, U64, U64)), watches : List(List(U64)), values : List(Truth), trail : List(U64), decisions : U64 }

truth : List(Truth), U64 -> Truth
truth = |values, lit| match values.get(lit // 2).ok_or(Free) {
	Free => Free
	Known(b) => Known(b == (lit % 2 == 0))
}

propagate : Solver, U64 -> Try((Solver, Bool), [OutOfBounds])
propagate = |solver, start| {
	var $clauses = solver.clauses
	var $watches = solver.watches
	var $values = solver.values
	var $trail = solver.trail
	var $at = start
	var $ok = True
	while $ok and $at < $trail.len() {
		lost = $trail.get($at)?.bitwise_xor(1)
		$at = $at + 1
		watching = $watches.get(lost)?
		var $kept = []
		for (index, id) in watching.iter().with_index() {
			(a, b, c) = $clauses.get(id)?
			first = if a == lost {
				b
			} else {
				a
			}
			status = truth($values, first)
			if status != Known(True) and truth($values, c) != Known(False) {
				$clauses = $clauses.set(id, (first, c, lost))?
				$watches = $watches.update(c, |list| list.append(id))?
			} else {
				$clauses = $clauses.set(id, (first, lost, c))?
				$kept = $kept.append(id)
				match status {
					Free => {
						$values = $values.set(first // 2, Known(first % 2 == 0))?
						$trail = $trail.append(first)
					}
					Known(False) => {
						$ok = False
						$kept = $kept.concat(watching.drop_first(index + 1))
						break
					}
					Known(True) => {}
				}
			}
		}
		$watches = $watches.set(lost, $kept)?
	}
	Ok(({ clauses: $clauses, watches: $watches, values: $values, trail: $trail, decisions: solver.decisions }, $ok))
}

solve : Solver, U64 -> Try((Solver, Bool), [OutOfBounds])
solve = |solver, start| {
	(state, consistent) = propagate(solver, start)?
	if !consistent {
		return Ok((state, False))
	}
	variable = match state.values.find_first_index(|v| v == Free) {
		Err(_) => {
			return Ok((state, True))
		}
		Ok(index) => index
	}
	mark = state.trail.len()
	var $current = { ..state, decisions: state.decisions + 1 }
	for lit in [2 * variable, 2 * variable + 1] {
		values = $current.values.set(variable, Known(lit % 2 == 0))?
		trial = { ..$current, values, trail: $current.trail.append(lit) }
		(result, ok) = solve(trial, mark)?
		if ok {
			return Ok((result, True))
		}
		# Backtrack assignments but retain the new watches.
		var $restored = result.values
		for x in result.trail.drop_first(mark) {
			$restored = $restored.set(x // 2, Free)?
		}
		$current = { ..result, values: $restored, trail: result.trail.take_first(mark) }
	}
	Ok(($current, False))
}

# SplitMix64
next : U64 -> (U64, U64)
next = |seed| {
	state = seed.plus_wrap(0x9e3779b97f4a7c15)
	a = state.bitwise_xor(state.shr_wrap(30)).times_wrap(0xbf58476d1ce4e5b9)
	b = a.bitwise_xor(a.shr_wrap(27)).times_wrap(0x94d049bb133111eb)
	(state, b.bitwise_xor(b.shr_wrap(31)))
}
