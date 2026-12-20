// Interpreter: parse a small Lisp into trees, and walk them to run it.
import std;
import os;

enum Operator { Add, Subtract, Multiply, Remainder, Less }

enum Expr {
    Number { n: u64 },
    Argument { index: i64 },
    If { condition: Expr..&<u32>, then: Expr..&<u32>, otherwise: Expr..&<u32> },
    Binary { operator: Operator, a: Expr..&<u32>, b: Expr..&<u32> },
    Call { function: i64, arguments: (Expr..&<u32>)[..8] },
}

fn find(names: const u8[:][:], name: const u8[:]) -> i64 {
    let at = position(names, name);
    guard at >= 0 else { abort(str("unknown name: ", name)); }
    return at;
}

fn main() {
    let given = args();
    guard given.len > 1 else { abort("usage: interpreter N < PROGRAM"); }
    let n, ok = parse_uint(given[1]);
    guard ok else { abort("usage: interpreter N < PROGRAM"); }
    var source: u8[>..] = [];
    read_stdin(source);

    // The tokens are slices of the source: a parenthesis, or a run of
    // anything else up to white space or a parenthesis.
    var tokens: const u8[:][>..] = [];
    var i = 0;
    while i < source.len {
        let c = source[i];
        if c == ' ' || c == '\n' || c == '\t' || c == '\r' { i++; continue; }
        let start = i;
        i++;
        if c != '(' && c != ')' {
            while i < source.len && find(" \n\t\r()", source[i..i + 1]) < 0 { i++; }
        }
        tokens.push(source[start..i]);
    }

    var pool: Expr..[>..] = [];
    var functions: const u8[:][>..] = [];
    var parameters: const u8[:][>..] = [];
    // A call's arguments wait here, above those of the calls around it,
    // until the call's node is built.
    var parts: (Expr..&)[>..<] = [];
    var at = 0;

    fn next() -> const u8[:] {
        guard at < tokens.len else { abort("unexpected end"); }
        at++;
        return tokens[at - 1];
    }

    fn expect(wanted: const u8[:]) {
        let token = next();
        guard token == wanted else { abort(str("unexpected token: ", token)); }
    }

    recursive fn expr() -> Expr..& {
        let token = next();
        if token != "(" {
            let number, is_number = parse_uint(token);
            if is_number { return pool.push(Expr.Number { n: number }); }
            return pool.push(Expr.Argument { index: find(parameters, token) });
        }
        let head = next();
        let mark = parts.len;
        while at < tokens.len && tokens[at] != ")" { parts.push(expr()); }
        expect(")");
        let count = parts.len - mark;
        if head == "if" {
            guard count == 3 else { abort("wrong number of operands"); }
            let node: Expr..& = pool.push(Expr.If { condition: parts[mark], then: parts[mark + 1], otherwise: parts[mark + 2] });
            parts.resize(mark);
            return node;
        }
        let operator = if head == "+" { Operator.Add }
            else if head == "-" { Operator.Subtract }
            else if head == "*" { Operator.Multiply }
            else if head == "%" { Operator.Remainder }
            else if head == "<" { Operator.Less }
            else {
                let node: Expr..& = pool.push(Expr.Call { function: find(functions, head), arguments: [] });
                match node {
                    Call &call => { for part in parts[mark..] { call.arguments.push(part); } },
                    _ => {},
                }
                parts.resize(mark);
                return node;
            };
        guard count == 2 else { abort("wrong number of operands"); }
        let node: Expr..& = pool.push(Expr.Binary { operator: operator, a: parts[mark], b: parts[mark + 1] });
        parts.resize(mark);
        return node;
    }

    // The bodies of every function defined, in order.
    var bodies: (Expr..&)[>..] = [];
    while at < tokens.len {
        expect("(");
        expect("def");
        functions.push(next());
        expect("(");
        parameters.clear();
        loop {
            let token = next();
            if token == ")" { break; }
            parameters.push(token);
        }
        bodies.push(expr());
        expect(")");
    }
    guard bodies.len > 0 else { abort("no functions"); }

    // Each call's arguments are pushed here, and gone when it returns.
    var stack: u64[>..<] = [];

    recursive fn evaluate(e: Expr..&, base: i64) -> u64 {
        match e {
            Number x => x.n,
            Argument x => stack[base + x.index],
            If &x => if evaluate(x.condition, base) != 0 { evaluate(x.then, base) } else { evaluate(x.otherwise, base) },
            Binary &x => {
                let a = evaluate(x.a, base);
                let b = evaluate(x.b, base);
                match x.operator {
                    Add => a + b,
                    Subtract => a - b,
                    Multiply => a * b,
                    Remainder => a % b,
                    Less => if a < b { 1 } else { 0 },
                }
            },
            Call &x => {
                let mark = stack.len;
                for argument in x.arguments {
                    let value = evaluate(argument, base);
                    stack.push(value);
                }
                let result = evaluate(bodies[x.function], mark);
                stack.resize(mark);
                result
            },
        }
    }

    stack.push(n);
    print(evaluate(bodies[bodies.len - 1], 0));
}
