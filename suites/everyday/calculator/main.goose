// Calculator: work out lines such as `let x = 2; x * (3 + 4)`.
import std;
import os;
import dictionary;

// One line's value, or false where it is malformed or names something never
// given. Every failure, however deep in the parse, returns here at once.
fn calculate(line: const u8[:]) -> i64, bool {
    var names = dictionary<const u8[:], i64> {};
    var at = 0;

    fn skip_spaces() { while at < line.len && line[at] == ' ' { at++; } }

    fn accept(text: const u8[:]) -> bool {
        skip_spaces();
        guard starts_with(line[at..], text) else { return false; }
        at += text.len;
        return true;
    }

    fn expect(text: const u8[:]) {
        guard accept(text) else { return 0, false from calculate; }
    }

    fn take_name() -> const u8[:] {
        let start = at;
        while at < line.len && ascii::is_alpha(line[at]) { at++; }
        return line[start..at];
    }

    recursive fn sum() -> i64 {
        var total = product();
        loop {
            if accept("+") { total += product(); }
            else if accept("-") { total -= product(); }
            else { return total; }
        }
    }

    recursive fn product() -> i64 {
        var total = atom();
        while accept("*") { total *= atom(); }
        return total;
    }

    recursive fn atom() -> i64 {
        if accept("(") {
            let value = sum();
            expect(")");
            return value;
        }
        let start = at;
        while at < line.len && ascii::is_digit(line[at]) { at++; }
        if at > start {
            let value, ok = parse_int(line[start..at]);
            guard ok else { return 0, false from calculate; }
            return value;
        }
        let name = take_name();
        guard name.len > 0 else { return 0, false from calculate; }
        let value = names.get(name);
        guard value else { return 0, false from calculate; }
        return value;
    }

    while accept("let ") {
        let name = take_name();
        expect("=");
        let value = sum();
        expect(";");
        names.insert(name, value);
    }
    let value = sum();
    return value, at == line.len;
}

fn main() {
    var line: u8[>..] = [];
    var out: u8[>..] = [];
    while read_line(line) {
        let value, ok = calculate(line);
        if ok { format(out, value, "\n"); } else { out.append("error\n"); }
        line.clear();
        if out.len >= 65536 { write_stdout(out); out.clear(); }
    }
    write_stdout(out);
}
