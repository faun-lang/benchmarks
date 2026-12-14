// Quicksort: sort numbers, and print the smallest, the middle and the largest.

use std::error::Error;
use std::io;

fn sort<T: Ord>(items: &mut [T]) {
    if items.len() < 2 {
        return;
    }
    let mut middle = 0;
    for i in 1..items.len() {
        if items[i] < items[0] {
            middle += 1;
            items.swap(i, middle);
        }
    }
    items.swap(0, middle);
    let (smaller, larger) = items.split_at_mut(middle);
    sort(smaller);
    sort(&mut larger[1..]);
}

fn main() -> Result<(), Box<dyn Error>> {
    let mut numbers: Vec<u64> = Vec::new();
    for line in io::stdin().lines() {
        numbers.push(line?.parse()?);
    }
    sort(&mut numbers);
    for at in [0, numbers.len() / 2, numbers.len() - 1] {
        println!("{}", numbers[at]);
    }
    Ok(())
}
