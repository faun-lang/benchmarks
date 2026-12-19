// Quicksort: sort numbers, and print the smallest, the middle and the largest.
import std;
import os;

recursive fn quicksort(items: u64[:]) {
    if items.len < 2 { return; }
    var middle = 0;
    for i in 1..items.len {
        if items[i] < items[0] { middle++; swap(items[i], items[middle]); }
    }
    swap(items[0], items[middle]);
    quicksort(items[..middle]);
    quicksort(items[middle + 1..]);
}

fn main() {
    var line: u8[>..] = [];
    var numbers: u64[>..] = [];
    while read_line(line) {
        let n, ok = parse_uint(line);
        guard ok else { abort(str("not a number: ", line)); }
        numbers.push(n);
        line.clear();
    }
    guard numbers.len > 0 else { exit(1); }
    quicksort(numbers);
    print(numbers[0]);
    print(numbers[numbers.len / 2]);
    print(numbers[numbers.len - 1]);
}
