// Shortest path: count the steps across a maze of `#` walls and `.` floor.

use std::io::{self, Read};

/// How many steps there are from `start` to `goal`. A place is its offset in
/// the maze's text, and the one below it is `stride` further on.
fn walk(maze: &mut [u8], stride: usize, start: usize, goal: usize) -> Option<u32> {
    let mut reached = vec![start];
    maze[start] = b'#';
    let mut steps = 0;
    while !reached.is_empty() {
        let mut next = Vec::new();
        for at in reached {
            if at == goal {
                return Some(steps);
            }
            for to in [at - 1, at + 1, at - stride, at + stride] {
                if maze[to] == b'.' {
                    maze[to] = b'#';
                    next.push(to);
                }
            }
        }
        reached = next;
        steps += 1;
    }
    None
}

fn main() -> io::Result<()> {
    let mut maze = Vec::new();
    io::stdin().read_to_end(&mut maze)?;
    // The edges are wall, so the corners to walk between are one place in.
    let width = maze.iter().position(|&place| place == b'\n');
    let stride = width.expect("a maze has lines") + 1;
    let goal = maze.len() - stride - 3;
    match walk(&mut maze, stride, stride + 1, goal) {
        Some(steps) => println!("{steps} steps"),
        None => println!("no way through"),
    }
    Ok(())
}
