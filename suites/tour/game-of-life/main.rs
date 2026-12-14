// Game of Life: run a pattern for some generations, and print the last.

use std::io;

struct Grid(Vec<Vec<bool>>);

impl Grid {
    fn parse(text: &str) -> Grid {
        let row = |line: &str| line.chars().map(|cell| cell == '#').collect();
        Grid(text.lines().map(row).collect())
    }

    /// Whether there is life at a place, which may be past an edge.
    fn is_alive(&self, x: usize, y: usize) -> bool {
        let row = &self.0[y % self.0.len()];
        row[x % row.len()]
    }

    fn neighbours(&self, x: usize, y: usize) -> usize {
        let (left, above) = (x + self.0[y].len() - 1, y + self.0.len() - 1);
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

    fn next(&self) -> Grid {
        let row = |(y, row): (usize, &Vec<bool>)| {
            let cell = |(x, &cell)| match self.neighbours(x, y) {
                2 => cell,
                3 => true,
                _ => false,
            };
            row.iter().enumerate().map(cell).collect()
        };
        Grid(self.0.iter().enumerate().map(row).collect())
    }

    fn show(&self) -> String {
        let cell = |&cell: &bool| if cell { '#' } else { '.' };
        let rows: Vec<String> = self
            .0
            .iter()
            .map(|row| row.iter().map(cell).collect())
            .collect();
        rows.join("\n")
    }
}

fn main() -> io::Result<()> {
    let generations: u32 = std::env::args()
        .nth(1)
        .and_then(|n| n.parse().ok())
        .expect("usage: game-of-life GENERATIONS < PATTERN");
    let mut grid = Grid::parse(&io::read_to_string(io::stdin())?);
    for _ in 0..generations {
        grid = grid.next();
    }
    println!("{}", grid.show());
    Ok(())
}
