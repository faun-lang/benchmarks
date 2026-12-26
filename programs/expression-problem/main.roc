# Count, evaluate and simplify a tree of arithmetic expressions.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	expr = build(n, 1)
	simple = simplify(expr)
	for tree in [expr, simple] {
		Stdout.line!("${count(tree).to_str()} parts make ${evaluate(tree).to_str()}")?
	}
	Ok({})
}

Expr := [Number(U64), Add(Expr, Expr), Multiply(Expr, Expr)]

next : U64 -> U64
next = |s| s.times_wrap(6364136223846793005).plus_wrap(1442695040888963407)

build : U64, U64 -> Expr
build = |depth, s| if depth == 0 {
	Number(s.shr_wrap(33) % 4)
} else {
	a = build(depth - 1, next(s))
	b = build(depth - 1, next(s.plus_wrap(1)))
	if s.shr_wrap(40) % 2 == 0 {
		Add(a, b)
	} else {
		Multiply(a, b)
	}
}

count : Expr -> U64
count = |e| match e {
	Number(_) => 1
	Add(a, b) | Multiply(a, b) => 1 + count(a) + count(b)
}

evaluate : Expr -> U64
evaluate = |e| match e {
	Number(x) => x
	Add(a, b) => evaluate(a).plus_wrap(evaluate(b))
	Multiply(a, b) => evaluate(a).times_wrap(evaluate(b))
}

simplify : Expr -> Expr
simplify = |e| match e {
	Number(_) => e
	Add(a, b) => match (simplify(a), simplify(b)) {
		(Number(0), x) | (x, Number(0)) => x
		(x, y) => Add(x, y)
	}
	Multiply(a, b) => match (simplify(a), simplify(b)) {
		(Number(0), _) | (_, Number(0)) => Number(0)
		(Number(1), x) | (x, Number(1)) => x
		(x, y) => Multiply(x, y)
	}
}
