// JSON: parse a document from standard input, and count what it holds.
import std;
import os;
import json;

fn main() {
    var text: u8[>..] = [];
    read_stdin(text);
    var doc: json::Node[>..] = [];
    var decoded: u8[>..] = [];
    let root, err = json::parse(text, doc, decoded);
    guard root else { abort(err); }

    // How many values, the sum of the integers, and the bytes of the
    // strings, member names included. The parser keeps every value as a
    // node of one array, so walking the tree is going through the array.
    var values = 0;
    var ints = 0;
    var strings = 0;
    for &node in doc {
        values++;
        strings += node.key.len;
        match node.val {
            Int x => { ints += x.v; },
            Str x => { strings += x.s.len; },
            _ => {},
        }
    }
    print("values ", values, " ints ", ints, " strings ", strings);
}
