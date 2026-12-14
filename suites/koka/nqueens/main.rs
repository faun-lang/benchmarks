// Nqueens: count the ways to place n queens on an n by n board, none attacking
// another, by extending every partial placement a row at a time.
// A Rust translation of Koka's test/bench/koka/nqueens.kk (Apache-2.0), changed to
// take the board's size as an argument. Placements are linked lists that share
// their tails through `Rc`.

use std::rc::Rc;

// A placement: the column of the queen in each row, the latest first.
enum List {
    Nil,
    Cons(i32, Rc<List>),
}

use List::{Cons, Nil};

fn safe(queen: i32, diag: i32, xs: &List) -> bool {
    match xs {
        Cons(q, qs) => {
            queen != *q && queen != q + diag && queen != q - diag && safe(queen, diag + 1, qs)
        }
        Nil => true,
    }
}

fn append_safe(k: i32, xs: &Rc<List>, mut xss: Vec<Rc<List>>) -> Vec<Rc<List>> {
    for queen in (1..=k).rev() {
        if safe(queen, 1, xs) {
            xss.push(Rc::new(Cons(queen, xs.clone())));
        }
    }
    xss
}

fn extend(queen: i32, xss: &[Rc<List>]) -> Vec<Rc<List>> {
    let mut acc = Vec::new();
    for xs in xss {
        acc = append_safe(queen, xs, acc);
    }
    acc
}

fn find_solutions(n: i32, queen: i32) -> Vec<Rc<List>> {
    if queen == 0 {
        vec![Rc::new(Nil)]
    } else {
        extend(n, &find_solutions(n, queen - 1))
    }
}

fn main() {
    let n: i32 = std::env::args()
        .nth(1)
        .and_then(|s| s.parse().ok())
        .unwrap_or_else(|| std::process::exit(2));
    println!("{}", find_solutions(n, n).len());
}
