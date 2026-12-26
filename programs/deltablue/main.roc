# Incrementally maintain constraints on a chain and on scaled pairs.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	(marks, last) = chain(n)?
	Stdout.line!("chain: ${marks.to_str()} marks, end value ${last.to_str()}")?
	(count, a, b, c, d) = projection(n)?
	Stdout.line!("projection: ${count.to_str()} marks, values ${a.to_str()} ${b.to_str()} ${c.to_str()} ${d.to_str()}")
}

Kind : [Edit, Stay, Equal, Scale(U64, U64)]

Direction : [Forward, Backward, Neither]

Source : [Free, By(U64)]

Constraint : { kind : Kind, strength : I64, direction : Direction, from : U64, to : U64 }

Variable : { value : I64, links : List(U64), source : Source, mark : U64, strength : I64, stay : Bool }

Planner : { vars : List(Variable), rules : List(Constraint), marks : U64 }

Result(a) : Try(a, [OutOfBounds, ListWasEmpty, Cycle, Unsatisfied])

# Lower strengths take precedence.
required = -800.I64

preferred = -400.I64

strong_default = -200.I64

normal = 0.I64

weakest = 10000.I64

variable : I64 -> Variable
variable = |value| { value, links: [], source: Free, mark: 0, strength: weakest, stay: True }

input : Constraint -> U64
input = |c| if c.direction == Forward {
	c.from
} else {
	c.to
}

output : Constraint -> U64
output = |c| if c.direction == Backward {
	c.from
} else {
	c.to
}

inputs : Constraint -> List(U64)
inputs = |c| match c.kind {
	Edit | Stay => []
	Equal => [input(c)]
	Scale(s, o) => [input(c), s, o]
}

execute : List(Variable), Constraint -> Result(List(Variable))
execute = |vars, c| {
	value = match c.kind {
		Edit | Stay => {
			return Ok(vars)
		}
		Equal => vars.get(input(c))?.value
		Scale(s, o) => {
			scale = vars.get(s)?.value
			offset = vars.get(o)?.value
			v = vars.get(input(c))?.value
			if c.direction == Forward {
				v * scale + offset
			} else {
				(v - offset) // scale
			}
		}
	}
	vars.update(output(c), |v| { ..v, value })
}

recalculate : List(Variable), Constraint -> Result(List(Variable))
recalculate = |vars, c| {
	(strength, stay) = match c.kind {
		Edit => (c.strength, False)
		Stay => (c.strength, True)
		Equal | Scale(_, _) => {
			v = vars.get(input(c))?
			fixed = match c.kind {
				Scale(s, o) => v.stay and vars.get(s)?.stay and vars.get(o)?.stay
				_ => v.stay
			}
			(v.strength.max(c.strength), fixed)
		}
	}
	updated = vars.update(output(c), |v| { ..v, strength, stay })?
	if stay {
		execute(updated, c)
	} else {
		Ok(updated)
	}
}

consumers : List(U64), Variable, List(Constraint) -> Result(List(U64))
consumers = |todo, v, rules| {
	var $stack = todo
	for id in v.links {
		if v.source != By(id) and rules.get(id)?.direction != Neither {
			$stack = $stack.append(id)
		}
	}
	Ok($stack)
}

# Try each displaced constraint with the same mark until none remains.
add : Planner, U64 -> Result(Planner)
add = |{ vars, rules, marks }, id| {
	mark = marks + 1
	var $vars = vars
	var $rules = rules
	var $id = id
	while True {
		rule = $rules.get($id)?
		a = $vars.get(rule.from)?
		b = $vars.get(rule.to)?
		forward = rule.from == rule.to or a.mark == mark or (b.mark != mark and a.strength <= b.strength)
		c = {
			..rule,
			direction: if forward {
				Forward
			} else {
				Backward
			},
		}
		out = output(c)
		target = $vars.get(out)?
		if target.mark == mark or c.strength >= target.strength {
			if c.strength == required {
				return Err(Unsatisfied)
			}
			break
		}
		$rules = $rules.set($id, c)?
		for i in inputs(c) {
			$vars = $vars.update(i, |v| { ..v, mark })?
		}
		match target.source {
			Free => {}
			By(old) => {
				$rules = $rules.update(old, |r| { ..r, direction: Neither })?
			}
		}
		$vars = $vars.set(out, { ..target, source: By($id) })?
		var $todo = [$id]
		while !$todo.is_empty() {
			d = $rules.get($todo.last()?)?
			$todo = $todo.drop_last(1)
			if $vars.get(output(d))?.mark == mark {
				return Err(Cycle)
			}
			$vars = recalculate($vars, d)?
			$todo = consumers($todo, $vars.get(output(d))?, $rules)?
		}
		$vars = $vars.update(out, |v| { ..v, mark })?
		match target.source {
			Free => {
				break
			}
			By(old) => {
				$id = old
			}
		}
	}
	Ok({ vars: $vars, rules: $rules, marks: mark })
}

constrain : Planner, Kind, I64, U64, U64 -> Result(Planner)
constrain = |{ vars, rules, marks }, kind, strength, from, to| {
	id = rules.len()
	c = { kind, strength, from, to, direction: Neither }
	ends = match kind {
		Edit | Stay => [to]
		Equal => [from, to]
		Scale(s, o) => [from, to, s, o]
	}
	var $vars = vars
	for i in ends {
		# Take ownership of the incident list while adding a link.
		{ prev, list } = $vars.replace(i, variable(0))?
		$vars = list.set(i, { ..prev, links: prev.links.append(id) })?
	}
	add({ vars: $vars, rules: rules.append(c), marks }, id)
}

# Plans list the constraints in the order their inputs become known.
plan : Planner, U64 -> Result((Planner, List(U64)))
plan = |{ vars, rules, marks }, edit| {
	mark = marks + 1
	var $vars = vars
	var $todo = [edit]
	var $plan = []
	while !$todo.is_empty() {
		id = $todo.last()?
		$todo = $todo.drop_last(1)
		c = rules.get(id)?
		v = $vars.get(input(c))?
		out = output(c)
		target = $vars.get(out)?
		if target.mark != mark and (c.from == c.to or v.mark == mark or v.stay or v.source == Free) {
			$plan = $plan.append(id)
			$vars = $vars.set(out, { ..target, mark })?
			$todo = consumers($todo, target, rules)?
		}
	}
	Ok(({ vars: $vars, rules, marks: mark }, $plan))
}

# Detach the unary edit and restore unsatisfied constraints in strength order.
remove_edit : Planner, U64 -> Result(Planner)
remove_edit = |{ vars, rules, marks }, edit| {
	c = rules.get(edit)?
	rest = rules.update(edit, |r| { ..r, direction: Neither })?
	detached = vars.update(c.to, |v| { ..v, links: v.links.drop_if(|id| id == edit) })?
	if c.direction == Neither {
		return Ok({ vars: detached, rules: rest, marks })
	}
	var $vars = detached.update(c.to, |v| { ..v, source: Free, strength: weakest, stay: True })?
	var $todo = [c.to]
	var $missing = []
	while !$todo.is_empty() {
		v = $vars.get($todo.last()?)?
		$todo = $todo.drop_last(1)
		for id in v.links {
			d = rest.get(id)?
			if d.direction == Neither {
				$missing = $missing.append({ id, strength: d.strength })
			} else if v.source != By(id) {
				$vars = recalculate($vars, d)?
				$todo = $todo.append(output(d))
			}
		}
	}
	var $planner = { vars: $vars, rules: rest, marks }
	for item in $missing.sort_by(|x| x.strength) {
		$planner = add($planner, item.id)?
	}
	Ok($planner)
}

edit_values : Planner, U64, List(I64) -> Result(Planner)
edit_values = |planner, index, values| {
	edit = planner.rules.len()
	active = constrain(planner, Edit, preferred, index, index)?
	({ vars, rules, marks }, steps) = plan(active, edit)?
	var $vars = vars
	for value in values {
		$vars = $vars.update(index, |v| { ..v, value })?
		for id in steps {
			$vars = execute($vars, rules.get(id)?)?
		}
	}
	remove_edit({ vars: $vars, rules, marks }, edit)
}

chain : U64 -> Result((U64, I64))
chain = |n| {
	var $p = { vars: List.repeat(variable(0), n + 1), rules: [], marks: 1 }
	for i in 0..<n {
		$p = constrain($p, Equal, required, i, i + 1)?
	}
	$p = constrain($p, Stay, strong_default, n, n)?
	result = edit_values($p, 0, List.from_iter((0..<100.I64).iter()))?
	Ok((result.marks, result.vars.get(n)?.value))
}

sum_ends : List(Variable), U64 -> Result(I64)
sum_ends = |vars, n| {
	var $sum = 0.I64
	for i in 0..<n {
		$sum = $sum + vars.get(3 + 2 * i)?.value
	}
	Ok($sum)
}

projection : U64 -> Result((U64, I64, I64, I64, I64))
projection = |n| {
	var $initial = [variable(10), variable(1000)]
	for i in 1..=n {
		v = variable(i.to_i64_wrap())
		$initial = $initial.append(v).append(v)
	}
	var $p = { vars: $initial, rules: [], marks: 1 }
	for i in 0..<n {
		from = 2 + 2 * i
		$p = constrain($p, Stay, normal, from, from)?
		$p = constrain($p, Scale(0, 1), required, from, from + 1)?
	}
	$p = edit_values($p, 2 * n, List.repeat(17, 10))?
	first = $p.vars.get(2 * n + 1)?.value
	$p = edit_values($p, 2 * n + 1, List.repeat(1050, 10))?
	second = $p.vars.get(2 * n)?.value
	$p = edit_values($p, 0, List.repeat(5, 10))?
	third = sum_ends($p.vars, n)?
	$p = edit_values($p, 1, List.repeat(2000, 10))?
	Ok(($p.marks, first, second, third, sum_ends($p.vars, n)?))
}
