// Run-length encoding: write each run of a letter as the letter and a count.
import std;
import os;

fn encode(out: u8[>..]&, line: u8[:]) {
    var start = 0;
    while start < line.len {
        var end = start + 1;
        while end < line.len && line[end] == line[start] { end++; }
        out.push(line[start]);
        format(out, end - start);
        start = end;
    }
    out.push('\n');
}

fn main() {
    var line: u8[>..] = [];
    var out: u8[>..] = [];
    while read_line(line) {
        encode(out, line);
        line.clear();
        if out.len >= 65536 { write_stdout(out); out.clear(); }
    }
    write_stdout(out);
}
