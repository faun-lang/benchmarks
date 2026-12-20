// Edit distance: how many letters to change to turn one word into another.
import std;
import os;

fn distance(from: u8[:], to: u8[:]) -> i64 {
    // How far the letters of `from` so far are from each beginning of `to`.
    var row: i64[>..] = [];
    for i in to.len + 1 { row.push(i); }
    for letter in from {
        var corner = row[0];
        row[0] += 1;
        for i in to.len {
            let change = corner + (if letter != to[i] { 1 } else { 0 });
            corner = row[i + 1];
            row[i + 1] = min(change, min(row[i], corner) + 1);
        }
    }
    return row[to.len];
}

fn main() {
    var line: u8[>..] = [];
    var out: u8[>..] = [];
    while read_line(line) {
        let from, to, found = split_once(line, ' ');
        if found { format(out, from, " ", to, " ", distance(from, to), "\n"); }
        else { out.append("not two words\n"); }
        line.clear();
        if out.len >= 65536 { write_stdout(out); out.clear(); }
    }
    write_stdout(out);
}
