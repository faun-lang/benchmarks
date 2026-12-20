// Game of Life: run a pattern for some generations, and print the last.

use std::io;

struct Grid {
    width: usize,
    height: usize,
    /// The cells are a row after another.
    cells: Vec<bool>,
}

impl Grid {
    fn parse(text: &str) -> Grid {
        let rows: Vec<&str> = text.lines().collect();
        let cells = rows
            .iter()
            .flat_map(|row| row.bytes().map(|cell| cell == b'#'));
        Grid {
            width: rows.first().map_or(0, |row| row.len()),
            height: rows.len(),
            cells: cells.collect(),
        }
    }

    /// Whether there is life at a place, which may be past an edge.
    fn is_alive(&self, x: usize, y: usize) -> bool {
        self.cells[y % self.height * self.width + x % self.width]
    }

    fn neighbours(&self, x: usize, y: usize) -> usize {
        let (left, above) = (x + self.width - 1, y + self.height - 1);
        let mut count = 0;
        for dy in 0..3 {
            for dx in 0..3 {
                if (dx, dy) != (1, 1) && self.is_alive(left + dx, above + dy) {
                    count += 1;
                }
            }
        }
        count
    }

    /// Write the generation after this one into `next`, a grid of the same size.
    fn step(&self, next: &mut Grid) {
        for y in 0..self.height {
            for x in 0..self.width {
                next.cells[y * self.width + x] = match self.neighbours(x, y) {
                    2 => self.is_alive(x, y),
                    3 => true,
                    _ => false,
                };
            }
        }
    }

    fn print(&self) {
        for row in self.cells.chunks(self.width) {
            let line: String = row
                .iter()
                .map(|&cell| if cell { '#' } else { '.' })
                .collect();
            println!("{line}");
        }
    }
}

fn main() -> io::Result<()> {
    let generations: u32 = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .expect("usage: game-of-life GENERATIONS < PATTERN");
    let mut grid = Grid::parse(&io::read_to_string(io::stdin())?);
    let mut next = Grid {
        cells: grid.cells.clone(),
        ..grid
    };
    for _ in 0..generations {
        grid.step(&mut next);
        std::mem::swap(&mut grid, &mut next);
    }
    grid.print();
    Ok(())
}
