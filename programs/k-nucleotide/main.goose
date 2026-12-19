// K-nucleotide, after the benchmarks game's Go program, a transliteration of
// bearophile's by Isaac Gouy: each length of run counted in a pass of its own.
import std;
import dictionary;
import os;

struct Frequency { key: u8[:], count: i64 }

// Each run of `length` bases, as a slice of the sequence, and how often it occurs.
fn base_counts(seq: u8[:], length: i64) -> dictionary<u8[:], i64> {
    var counts = dictionary<u8[:], i64> {};
    for i in seq.len + 1 - length {
        counts.update(seq[i..i + length], 0) { it += 1; };
    }
    return counts;
}

fn sorted_frequencies(out: u8[>..]&, seq: u8[:], length: i64) {
    var counts = base_counts(seq, length);
    var rows: Frequency[>..] = [];
    counts.each() { key, count => rows.push(Frequency { key: key, count: count }); };
    sort(rows) { a, b => a.count > b.count || (a.count == b.count && compare(a.key, b.key) < 0) };
    let size = seq.len + 1 - length;
    for row in rows {
        format(out, row.key, " ");
        format_flt(out, 100.0 * row.count / size, 3);
        out.push('\n');
    }
    out.push('\n');
}

fn specific_count(seq: u8[:], code: u8[:]) -> i64 {
    var counts = base_counts(seq, code.len);
    let found = counts.get(code);
    return if found { found } else { 0 };
}

fn main() {
    var line: u8[>..] = [];
    while read_line(line) {
        if starts_with(line, ">THREE") { break; }
        line.clear();
    }
    var seq: u8[>..] = [];
    line.clear();
    while read_line(line) {
        if starts_with(line, ">") { break; }
        to_upper(line);
        seq.append(line);
        line.clear();
    }

    var out: u8[>..] = [];
    sorted_frequencies(out, seq, 1);
    sorted_frequencies(out, seq, 2);
    for code in ["GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"] {
        format(out, specific_count(seq, code), "\t", code, "\n");
    }
    write_stdout(out);
}
