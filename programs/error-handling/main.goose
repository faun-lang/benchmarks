// Errors that add up: price orders, and explain each that can't be.
import std;
import os;

// `about` is the word at fault, inside the order itself.
enum OrderError {
    None,
    Malformed,
    NotANumber { about: const u8[:] },
    OutOfStock { about: const u8[:] },
    UnknownItem { about: const u8[:] },
}

fn explain(out: u8[>..]&, e: OrderError.None) {}
fn explain(out: u8[>..]&, e: OrderError.Malformed) { out.append("not an order"); }
fn explain(out: u8[>..]&, e: OrderError.NotANumber) { format(out, e.about, " is not a number"); }
fn explain(out: u8[>..]&, e: OrderError.OutOfStock) { format(out, "not enough of ", e.about); }
fn explain(out: u8[>..]&, e: OrderError.UnknownItem) { format(out, "no such item as ", e.about); }

fn in_stock(item: const u8[:]) -> u64, OrderError {
    if item == "apple" { return 50, OrderError.None; }
    if item == "banana" { return 80, OrderError.None; }
    if item == "cherry" { return 100, OrderError.None; }
    return 0, OrderError.UnknownItem { about: item };
}

fn number(text: const u8[:]) -> u64, OrderError {
    let value, ok = parse_uint(text);
    guard ok && text.len > 0 && ascii::is_digit(text[0]) else {
        return 0, OrderError.NotANumber { about: text };
    }
    return value, OrderError.None;
}

fn failed(e: OrderError) -> bool { match e { None => false, _ => true } }

// The price of an order, or what is wrong with it.
fn price(order: const u8[:]) -> u64, OrderError {
    let words = split(order, ' ');
    guard words.len == 3 else { return 0, OrderError.Malformed; }
    let stock, e1 = in_stock(words[0]);
    if failed(e1) { return 0, e1; }
    let quantity, e2 = number(words[1]);
    if failed(e2) { return 0, e2; }
    let each, e3 = number(words[2]);
    if failed(e3) { return 0, e3; }
    guard quantity <= stock else { return 0, OrderError.OutOfStock { about: words[0] }; }
    return quantity * each, OrderError.None;
}

fn main() {
    let given = args();
    let path = if given.len > 1 { given[1] } else { "" };
    var text: u8[>..] = [];
    guard read_file(path, text) else {
        write_stderr(str("can't open ", path, "\n"));
        exit(1);
    }
    var out: u8[>..] = [];
    var total: u64 = 0;
    var at = 0;
    // The last line ends in a newline, after which there is no order.
    let lines = if text.len > 0 && text[text.len - 1] == '\n' { text[..text.len - 1] } else { text };
    if lines.len > 0 {
        each_split(lines, '\n') {
            at++;
            let cost, error = price(it);
            if failed(error) {
                format(out, "order ", at, ": ");
                explain(out, error);
                out.push('\n');
                if out.len >= 65536 { write_stdout(out); out.clear(); }
            } else {
                total += cost;
            }
        };
    }
    format(out, "total ", total, "\n");
    write_stdout(out);
}
