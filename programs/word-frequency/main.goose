// Word frequency: count the words of a text, and print the twenty most frequent.
import std;
import os;
import dictionary;

struct Entry { word: u8[:], count: i64 }

// A word is a run of letters, and any character past ASCII is one.
fn in_word(c: u8) -> bool { ascii::is_alpha(c) || c >= 128 }

fn main() {
    var text: u8[>..] = [];
    read_stdin(text);
    to_lower(text);

    // Each word is a slice of the text, so none is copied.
    var counts = dictionary<u8[:], i64> {};
    var i = 0;
    while i < text.len {
        while i < text.len && !in_word(text[i]) { i++; }
        let start = i;
        while i < text.len && in_word(text[i]) { i++; }
        if i > start { counts.update(text[start..i], 0) { it += 1; }; }
    }

    // The most frequent first, and words as frequent in order.
    var entries: Entry[>..] = [];
    counts.each() { word, count => entries.push(Entry { word: word, count: count }); };
    sort(entries) { a, b => a.count > b.count || (a.count == b.count && compare(a.word, b.word) < 0) };

    print(entries.len, " words");
    for e in entries[..min(entries.len, 20)] { print(e.count, "\t", e.word); }
}
