// Json: parse a JSON document again and again into a tree of values.
import std;
import os;

// A value, its name if it is an object's member, and the next value in the
// same array or object.
struct Node { next: Node&<u32>?, name: u8[varint], value: Json.. }

enum Json {
    Null,
    Bool { value: bool },
    Number { value: i64 },
    String { text: u8[varint] },
    Array { first: Node&<u32>? },
    Object { first: Node&<u32>? },
}

// The value the text holds, its nodes pushed onto `pool`, each after the
// values inside it.
fn parse(text: u8[:], pool: Node[>..]&) -> Node& {
    var at = 0;

    // The next byte that is not a space, 0 at the end.
    fn peek() -> u8 {
        while at < text.len && (text[at] == ' ' || text[at] == '\n' || text[at] == '\r' || text[at] == '\t') { at++; }
        return if at < text.len { text[at] } else { 0 };
    }

    fn accept(byte: u8) -> bool {
        if peek() != byte { return false; }
        at++;
        return true;
    }

    fn expect(byte: u8) {
        if !accept(byte) { abort("malformed JSON"); }
    }

    fn literal(word: u8[:]) {
        if at + word.len > text.len || text[at..at + word.len] != word { abort("malformed JSON"); }
        at += word.len;
    }

    fn string() -> u8[:] {
        expect('"');
        let start = at;
        while at < text.len && text[at] != '"' { at++; }
        expect('"');
        return text[start..at - 1];
    }

    fn number() -> i64 {
        let start = at;
        while at < text.len && (text[at] == '-' || (text[at] >= '0' && text[at] <= '9')) { at++; }
        let number, ok = parse_int(text[start..at]);
        if !ok { abort("malformed JSON"); }
        return number;
    }

    recursive fn member(named: bool) -> Node& {
        if !named { return value(""); }
        let name = string();
        expect(':');
        return value(name);
    }

    // The first value of an array or object, linked to the rest, or null if
    // it is empty.
    recursive fn members(close: u8, named: bool) -> Node? {
        at++;
        if accept(close) { return null; }
        let first .= member(named);
        var last .= first;
        while accept(',') {
            let next .= member(named);
            last.next .= next;
            last .= next;
        }
        expect(close);
        return first;
    }

    recursive fn value(name: u8[:]) -> Node& {
        let byte = peek();
        if byte == 'n' {
            literal("null");
            return pool.push(Node { next: null, name: name, value: Json.Null });
        }
        if byte == 't' || byte == 'f' {
            literal(if byte == 't' { "true" } else { "false" });
            return pool.push(Node { next: null, name: name, value: Json.Bool { value: byte == 't' } });
        }
        if byte == '"' { return pool.push(Node { next: null, name: name, value: Json.String { text: string() } }); }
        if byte == '[' {
            let first = members(']', false);
            return pool.push(Node { next: null, name: name, value: Json.Array { first: first } });
        }
        if byte == '{' {
            let first = members('}', true);
            return pool.push(Node { next: null, name: name, value: Json.Object { first: first } });
        }
        return pool.push(Node { next: null, name: name, value: Json.Number { value: number() } });
    }

    let root .= value("");
    if peek() != 0 { abort("malformed JSON"); }
    return root;
}

struct Totals { values: i64, bytes: i64, sum: i64 }

// Count each value from `node` on, and everything in it: the bytes of each
// string and name, and each number.
recursive fn add(totals: Totals&, node: Node?) {
    var next = node;
    while next {
        totals.values++;
        totals.bytes += next.name.len;
        match next.value {
            Number &number => { totals.sum += number.value; },
            String &string => { totals.bytes += string.text.len; },
            Array &array => add(totals, array.first),
            Object &object => add(totals, object.first),
            _ => {},
        }
        next .= next.next;
    }
}

fn main() {
    let runs, ok = parse_int(args()[1]);
    guard ok else { abort("usage: json RUNS < DOCUMENT"); }
    var document: u8[>..] = [];
    read_stdin(document);
    var totals = Totals { values: 0, bytes: 0, sum: 0 };
    for run in runs {
        let text = str("[", run, ",", document, "]");
        var pool: Node[>..] = [];
        add(totals, parse(text, pool));
    }
    print(totals.values, " ", totals.bytes, " ", totals.sum);
}
