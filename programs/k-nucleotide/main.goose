// K-nucleotide: count every run of k bases of a DNA sequence in a hash map.
import std;
import dictionary;
import os;

struct Entry { key: u64, count: i64 }

fn code(base: u8) -> u64 {
    if base == 'A' || base == 'a' { return 0; }
    if base == 'C' || base == 'c' { return 1; }
    if base == 'G' || base == 'g' { return 2; }
    return 3;
}

// Each run of k bases is keyed by its bases, two bits each.
fn count(sequence: u64[:], k: i64) -> dictionary<u64, i64> {
    let mask: u64 = (1 << (2 * k)) - 1;
    var counts = dictionary<u64, i64> {};
    var key: u64 = 0;
    for i in sequence.len {
        key = ((key << 2) | sequence[i]) & mask;
        if i + 1 >= k { counts.update(key, 0) { it += 1; }; }
    }
    return counts;
}

fn print_frequencies(out: u8[>..]&, sequence: u64[:], k: i64) {
    var counts = count(sequence, k);
    var entries: Entry[>..] = [];
    counts.each() { key, count => entries.push(Entry { key: key, count: count }); };
    // The most frequent first, and those as frequent in order of their bases.
    sort(entries) { a, b => a.count > b.count || (a.count == b.count && a.key < b.key) };
    let total = sequence.len - k + 1;
    for entry in entries {
        for j in k { out.push("ACGT"[((entry.key >> (2 * (k - 1 - j))) & 3) as i64]); }
        out.push(' ');
        format_flt(out, 100.0 * entry.count / total, 3);
        out.push('\n');
    }
    out.push('\n');
}

fn print_count(out: u8[>..]&, sequence: u64[:], run: u8[:]) {
    var key: u64 = 0;
    for base in run { key = (key << 2) | code(base); }
    var counts = count(sequence, run.len);
    let found = counts.get(key);
    format(out, if found { found } else { 0 }, "\t", run, "\n");
}

fn main() {
    var line: u8[>..] = [];
    while read_line(line) {
        if starts_with(line, ">THREE") { break; }
        line.clear();
    }
    var sequence: u64[>..] = [];
    line.clear();
    while read_line(line) {
        if starts_with(line, ">") { break; }
        for base in line { sequence.push(code(base)); }
        line.clear();
    }

    var out: u8[>..] = [];
    print_frequencies(out, sequence, 1);
    print_frequencies(out, sequence, 2);
    for run in ["GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"] {
        print_count(out, sequence, run);
    }
    write_stdout(out);
}
