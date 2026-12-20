// Quicksort: sort random numbers in place by recursive quicksort.
import std;
import os;

// Hoare's partition around the middle number, then each part sorted.
recursive fn quicksort(numbers: u64[:]) {
    if numbers.len < 2 { return; }
    let pivot = numbers[(numbers.len - 1) / 2];
    var i = 0;
    var j = numbers.len - 1;
    loop {
        while numbers[i] < pivot { i++; }
        while numbers[j] > pivot { j--; }
        if i >= j { break; }
        swap_at(numbers, i, j);
        i++;
        j--;
    }
    quicksort(numbers[..j + 1]);
    quicksort(numbers[j + 1..]);
}

fn main() {
    let n, ok = parse_int(args()[1]);
    guard ok else { abort("usage: quicksort N"); }
    var numbers: u64[>..] = [];
    var x: u64 = 0;
    for i in n {
        x = x * 6364136223846793005 + 1442695040888963407;
        numbers.push(x);
    }

    quicksort(numbers);
    for i in 1..n {
        if numbers[i - 1] > numbers[i] { abort("not sorted"); }
    }
    print(numbers[0], " ", numbers[n / 2], " ", numbers[n - 1]);
}
