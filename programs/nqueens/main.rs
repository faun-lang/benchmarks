// Nqueens: count the ways to place n queens on an n by n board, a row at a time.

use std::rc::Rc;

// A placement: the column of the queen in each row so far, the latest first.
struct Queen {
    column: usize,
    before: Placement,
}

type Placement = Option<Rc<Queen>>;

fn safe(column: usize, mut placement: &Placement) -> bool {
    let mut rows = 1;
    while let Some(queen) = placement {
        if column == queen.column || column == queen.column + rows || column + rows == queen.column
        {
            return false;
        }
        placement = &queen.before;
        rows += 1;
    }
    true
}

fn extend(size: usize, placements: &[Placement]) -> Vec<Placement> {
    let mut extended = Vec::new();
    for placement in placements {
        for column in 0..size {
            if safe(column, placement) {
                let before = placement.clone();
                extended.push(Some(Rc::new(Queen { column, before })));
            }
        }
    }
    extended
}

fn main() {
    let size: usize = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(8);
    let mut placements = vec![None];
    for _ in 0..size {
        placements = extend(size, &placements);
    }
    println!("{}", placements.len());
}
