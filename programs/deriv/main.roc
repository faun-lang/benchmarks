# Differentiate x^x repeatedly and count the leaves after each step.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $expr = Power(X, X)
	for _ in 0..<n {
		$expr = derivative($expr)
		Stdout.line!(leaves($expr).to_str())?
	}
	Ok({})
}

Expr := [Num(I64), X, Sum(Expr, Expr), Product(Expr, Expr), Power(Expr, Expr), Log(Expr)]

add : Expr, Expr -> Expr
add = |f, g|
	match (f, g) {
		(Num(a), Num(b)) => Num(a + b)
		(Num(0), _) => g
		(_, Num(0)) => f
		(_, Num(_)) => add(g, f)
		(Num(a), Sum(Num(b), rest)) => add(Num(a + b), rest)
		(_, Sum(Num(b), rest)) => add(Num(b), add(f, rest))
		(Sum(a, b), _) => add(a, add(b, g))
		_ => Sum(f, g)
	}

mul : Expr, Expr -> Expr
mul = |f, g|
	match (f, g) {
		(Num(a), Num(b)) => Num(a * b)
		(Num(0), _) | (_, Num(0)) => Num(0)
		(Num(1), _) => g
		(_, Num(1)) => f
		(_, Num(_)) => mul(g, f)
		(Num(a), Product(Num(b), rest)) => mul(Num(a * b), rest)
		(_, Product(Num(b), rest)) => mul(Num(b), mul(f, rest))
		(Product(a, b), _) => mul(a, mul(b, g))
		_ => Product(f, g)
	}

power : Expr, Expr -> Expr
power = |f, g|
	match g {
		Num(0) => Num(1)
		Num(1) => f
		_ => Power(f, g)
	}

derivative : Expr -> Expr
derivative = |expr|
	match expr {
		Num(_) => Num(0)
		X => Num(1)
		Sum(f, g) => add(derivative(f), derivative(g))
		Product(f, g) => add(mul(f, derivative(g)), mul(g, derivative(f)))
		Power(f, g) => {
			base = mul(mul(g, derivative(f)), power(f, Num(-1)))
			exponent = mul(Log(f), derivative(g))
			mul(expr, add(base, exponent))
		}
		Log(f) => mul(derivative(f), power(f, Num(-1)))
	}

leaves : Expr -> U64
leaves = |expr|
	match expr {
		Num(_) | X => 1
		Log(f) => leaves(f)
		Sum(f, g) | Product(f, g) | Power(f, g) => leaves(f) + leaves(g)
	}
