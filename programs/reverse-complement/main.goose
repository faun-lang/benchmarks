// Reverse-complement: write each DNA record as its strand's other half, back to front.
import std;
import os;

fn complements() -> u8[256] {
    let codes = "ACGTUMRWSYKVHDBN";
    let others = "TGCAAKYWSRMBDHVN";
    var table: u8[256] = [0; 256];
    for i in 256 { table[i] = i as u8; }
    for i in codes.len {
        table[codes[i] as i64] = others[i];
        table[(codes[i] - 'A' + 'a') as i64] = others[i];
    }
    return table;
}

// Output goes out in blocks, as a buffered writer's would.
fn write_reversed(out: u8[>..]&, bases: u8[:], table: u8[:]) {
    reverse(bases);
    for i in bases.len { bases[i] = table[bases[i] as i64]; }
    var start = 0;
    while start < bases.len {
        out.append(bases[start..min(start + 60, bases.len)]);
        out.push('\n');
        if out.len >= 65536 { write_stdout(out); out.clear(); }
        start += 60;
    }
}

fn main() {
    let table = complements();
    var line: u8[>..] = [];
    var bases: u8[>..] = [];
    var out: u8[>..] = [];
    while read_line(line) {
        if starts_with(line, ">") {
            write_reversed(out, bases, table);
            bases.clear();
            out.append(line);
            out.push('\n');
        } else {
            bases.append(line);
        }
        line.clear();
    }
    write_reversed(out, bases, table);
    write_stdout(out);
}
