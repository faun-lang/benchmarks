// Parser combinators: work out lines of arithmetic with a parser built from combinators.
import std;
import os;

struct Binding { name: const u8[:], value: i64 }

// The line, how far a parser has read it, and how many bindings it can see.
// A parser that fails leaves it changed, and a combinator that tries again
// puts back a copy of it.
struct Input { text: const u8[:], at: i64, bound: i64 }

fn skip_spaces(input: Input&) {
    while input.at < input.text.len && input.text[input.at] == ' ' { input.at++; }
}

fn token(input: Input&, word: const u8[:]) -> const u8[:], bool {
    skip_spaces(input);
    if !starts_with(input.text[input.at..], word) { return "", false; }
    input.at += word.len;
    return word, true;
}

fn span<Matches>(input: Input&) -> const u8[:], bool {
    skip_spaces(input);
    let start = input.at;
    while input.at < input.text.len && Matches(input.text[input.at]) { input.at++; }
    return input.text[start..input.at], input.at > start;
}

fn number(input: Input&) -> i64, bool {
    let digits, ok = span(input) { it >= '0' && it <= '9' };
    if !ok { return 0, false; }
    return parse_int(digits);
}

fn name(input: Input&) -> const u8[:], bool {
    return span(input) { it >= 'a' && it <= 'z' };
}

// Goose cannot store or return a function, so a combinator is given its
// parsers when it is called, and runs them then.

// One parser then another, keeping the first's result, the second's, or both.
fn left<T, First, Second>(input: Input&) -> T, bool {
    let value, ok = First(input);
    if !ok { return value, false; }
    let _, matched = Second(input);
    return value, matched;
}

fn right<T, First, Second>(input: Input&) -> T, bool {
    let _, ok = First(input);
    if !ok { return default<T>(), false; }
    return Second(input);
}

fn both<A, B, First, Second>(input: Input&) -> A, B, bool {
    let a, ok = First(input);
    if !ok { return a, default<B>(), false; }
    let b, matched = Second(input);
    return a, b, matched;
}

fn choice<T, First, Second>(input: Input&) -> T, bool {
    let start = input;
    let value, ok = First(input);
    if ok { return value, true; }
    input = start;
    return Second(input);
}

// Returns how many times the parser matched, as nothing reads their results.
fn many<Repeated>(input: Input&) -> i64, bool {
    var count = 0;
    var start = input;
    loop {
        let _, ok = Repeated(input);
        if !ok { break; }
        count++;
        start = input;
    }
    input = start;
    return count, true;
}

fn map<T, Mapped, Function>(input: Input&) -> T, bool {
    let value, ok = Mapped(input);
    if !ok { return default<T>(), false; }
    return Function(value), true;
}

enum Operation { Add, Subtract, Multiply }

fn apply(operation: Operation, a: i64, b: i64) -> i64 {
    return match operation {
        Add => a + b,
        Subtract => a - b,
        Multiply => a * b,
    };
}

// One or more operands with an operator between each two, worked out from
// the left, as Parsec's `chainl1`. The operator yields an `Operation`, as
// it cannot yield a function.
fn chain<Operand, Operator>(input: Input&) -> i64, bool {
    var value, ok = Operand(input);
    if !ok { return 0, false; }
    loop {
        let start = input;
        let operation, next, matched = both<Operation, i64>(input, Operator, Operand);
        if !matched {
            input = start;
            return value, true;
        }
        value = apply(operation, value, next);
    }
}

// What the line works out to, or false if it is wrong.
fn work_out(text: const u8[:]) -> i64, bool {
    var input = Input { text: text, at: 0, bound: 0 };
    var bindings: Binding[>..<] = [];

    // The value bound to a name.
    fn variable(input: Input&) -> i64, bool {
        let found, ok = name(input);
        if !ok { return 0, false; }
        var i = input.bound;
        while i > 0 {
            i--;
            if bindings[i].name == found { return bindings[i].value, true; }
        }
        return 0, false;
    }

    fn open(input: Input&) -> const u8[:], bool { return token(input, "("); }
    fn close(input: Input&) -> const u8[:], bool { return token(input, ")"); }
    fn plus(input: Input&) -> const u8[:], bool { return token(input, "+"); }
    fn minus(input: Input&) -> const u8[:], bool { return token(input, "-"); }
    fn times(input: Input&) -> const u8[:], bool { return token(input, "*"); }

    fn adding(input: Input&) -> Operation, bool { return map<Operation>(input, plus) { Operation.Add }; }
    fn subtracting(input: Input&) -> Operation, bool { return map<Operation>(input, minus) { Operation.Subtract }; }
    fn additive(input: Input&) -> Operation, bool { return choice<Operation>(input, adding, subtracting); }
    fn multiplicative(input: Input&) -> Operation, bool { return map<Operation>(input, times) { Operation.Multiply }; }

    recursive fn expression(input: Input&) -> i64, bool { return chain(input, term, additive); }
    fn term(input: Input&) -> i64, bool { return chain(input, factor, multiplicative); }
    fn closed(input: Input&) -> i64, bool { return left<i64>(input, expression, close); }
    fn parenthesized(input: Input&) -> i64, bool { return right<i64>(input, open, closed); }
    fn variable_or_parenthesized(input: Input&) -> i64, bool { return choice<i64>(input, variable, parenthesized); }
    fn factor(input: Input&) -> i64, bool { return choice<i64>(input, number, variable_or_parenthesized); }

    fn let_keyword(input: Input&) -> const u8[:], bool { return token(input, "let"); }
    fn equals(input: Input&) -> const u8[:], bool { return token(input, "="); }
    fn semicolon(input: Input&) -> const u8[:], bool { return token(input, ";"); }
    fn bound_name(input: Input&) -> const u8[:], bool { return right<const u8[:]>(input, let_keyword, name); }
    fn terminated(input: Input&) -> i64, bool { return left<i64>(input, expression, semicolon); }
    fn bound_value(input: Input&) -> i64, bool { return right<i64>(input, equals, terminated); }

    // Binds a name to its value for the rest of the line.
    fn definition(input: Input&) -> i64, bool {
        let found, value, ok = both<const u8[:], i64>(input, bound_name, bound_value);
        if !ok { return 0, false; }
        // Bindings past `bound` were made by parsers that failed since.
        bindings.resize(input.bound);
        bindings.push(Binding { name: found, value: value });
        input.bound++;
        return value, true;
    }

    fn end(input: Input&) -> i64, bool {
        skip_spaces(input);
        return 0, input.at == input.text.len;
    }

    fn definitions(input: Input&) -> i64, bool { return many(input, definition); }
    fn result(input: Input&) -> i64, bool { return left<i64>(input, expression, end); }

    return right<i64>(input, definitions, result);
}

fn main() {
    var text: u8[>..] = [];
    read_stdin(text);
    var lines = 0;
    var wrong = 0;
    var total = 0;
    each_split(trim_end(text), '\n') {
        lines++;
        let value, ok = work_out(it);
        if ok { total += value; } else { wrong++; }
    };
    print("lines ", lines, "\nwrong ", wrong, "\ntotal ", total);
}
