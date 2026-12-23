// Concordance: list the words of a text in alphabetical order, each with the lines it is on.
import std;
import os;

// Goose has no sorted map, so the program has one of its own, an AVL tree. A
// node names its children by their places in `nodes`, -1 for none.
struct Node { word: const u8[:], first: i64, last: i64, left: i64, right: i64, height: i64 }

var nodes: Node[>..] = [];

// The lines of every word, each naming the word's next by its place here, or
// -1, as an array cannot hold arrays that grow.
struct Line { number: i64, next: i64 }

var lines: Line[>..] = [];

fn height(tree: i64) -> i64 {
    if tree < 0 { return 0; }
    return nodes[tree].height;
}

fn set_height(tree: i64) {
    let node .= nodes[tree];
    node.height = 1 + max(height(node.left), height(node.right));
}

fn rotate_left(tree: i64) -> i64 {
    let right = nodes[tree].right;
    nodes[tree].right = nodes[right].left;
    nodes[right].left = tree;
    set_height(tree);
    set_height(right);
    return right;
}

fn rotate_right(tree: i64) -> i64 {
    let left = nodes[tree].left;
    nodes[tree].left = nodes[left].right;
    nodes[left].right = tree;
    set_height(tree);
    set_height(left);
    return left;
}

// Restores the balance of a node whose sides differ in height by two at most.
fn balance(tree: i64) -> i64 {
    let left = nodes[tree].left;
    let right = nodes[tree].right;
    if height(left) > height(right) + 1 {
        if height(nodes[left].left) < height(nodes[left].right) {
            nodes[tree].left = rotate_left(left);
        }
        return rotate_right(tree);
    }
    if height(right) > height(left) + 1 {
        if height(nodes[right].right) < height(nodes[right].left) {
            nodes[tree].right = rotate_right(right);
        }
        return rotate_left(tree);
    }
    set_height(tree);
    return tree;
}

// Adds the line to the word's, unless it is the last of them already.
recursive fn add(tree: i64, word: const u8[:], number: i64) -> i64 {
    if tree < 0 {
        lines.push(Line { number: number, next: -1 });
        let only = lines.len - 1;
        nodes.push(Node { word: word, first: only, last: only, left: -1, right: -1, height: 1 });
        return nodes.len - 1;
    }
    let node = nodes[tree];
    let order = compare(word, node.word);
    if order < 0 { nodes[tree].left = add(node.left, word, number); }
    else if order > 0 { nodes[tree].right = add(node.right, word, number); }
    else {
        if lines[node.last].number != number {
            lines.push(Line { number: number, next: -1 });
            lines[node.last].next = lines.len - 1;
            nodes[tree].last = lines.len - 1;
        }
        return tree;
    }
    return balance(tree);
}

recursive fn write_words(tree: i64, out: u8[>..]&) {
    if tree < 0 { return; }
    let node = nodes[tree];
    write_words(node.left, out);
    out.append(node.word);
    var at = node.first;
    while at >= 0 {
        format(out, " ", lines[at].number);
        at = lines[at].next;
    }
    out.append("\n");
    write_words(node.right, out);
}

// How many words there are from `low` up to but not including `high`.
recursive fn count_range(tree: i64, low: const u8[:], high: const u8[:]) -> i64 {
    if tree < 0 { return 0; }
    let node = nodes[tree];
    if compare(node.word, low) < 0 { return count_range(node.right, low, high); }
    if compare(node.word, high) >= 0 { return count_range(node.left, low, high); }
    return count_range(node.left, low, high) + 1 + count_range(node.right, low, high);
}

// A word is a run of letters, and any character past ASCII is one.
fn in_word(c: u8) -> bool { ascii::is_alpha(c) || c >= 128 }

// The text the words are slices of, so that none is copied.
var text: u8[>..] = [];

fn main() {
    read_stdin(text);
    to_lower(text);
    var index = -1;
    var line = 1;
    var i = 0;
    while i < text.len {
        while i < text.len && !in_word(text[i]) {
            if text[i] == '\n' { line++; }
            i++;
        }
        let start = i;
        while i < text.len && in_word(text[i]) { i++; }
        if i > start { index = add(index, text[start..i], line); }
    }
    var out: u8[>..] = [];
    write_words(index, out);
    write_stdout(out);

    var most = 0;
    var start: u8[2] = "aa";
    let letters = "abcdefghijklmnopqrstuvwxyz";
    for a in letters {
        for b in letters {
            let count = count_range(index, [a, b], [a, b + 1]);
            if count > most {
                most = count;
                start = [a, b];
            }
        }
    }
    print("most start with ", start[..], ": ", most);
}
