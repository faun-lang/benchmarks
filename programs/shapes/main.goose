// Shapes: add up the areas of the shapes described, a line each.
import std;
import os;

enum Shape {
    Square { side: u64 },
    Rectangle { width: u64, height: u64 },
    Triangle { base: u64, height: u64 },
}

fn area(s: Shape.Square) -> u64 { s.side * s.side }
fn area(s: Shape.Rectangle) -> u64 { s.width * s.height }
fn area(s: Shape.Triangle) -> u64 { s.base * s.height / 2 }

// The shape a line describes, and whether it describes one.
fn parse(line: u8[:]) -> Shape, bool {
    let words = split(line, ' ');
    if words.len == 2 && words[0] == "square" {
        let side, ok = parse_uint(words[1]);
        return Shape.Square { side: side }, ok;
    }
    if words.len == 3 {
        let a, ok_a = parse_uint(words[1]);
        let b, ok_b = parse_uint(words[2]);
        if words[0] == "rectangle" { return Shape.Rectangle { width: a, height: b }, ok_a && ok_b; }
        if words[0] == "triangle" { return Shape.Triangle { base: a, height: b }, ok_a && ok_b; }
    }
    return Shape.Square { side: 0 }, false;
}

fn main() {
    var total: u64 = 0;
    var bad = 0;
    var line: u8[>..] = [];
    while read_line(line) {
        let shape, ok = parse(line);
        if ok { total += area(shape); } else { bad++; }
        line.clear();
    }
    print("total area ", total);
    print("bad lines ", bad);
}
