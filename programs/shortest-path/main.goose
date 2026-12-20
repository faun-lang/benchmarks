// Shortest path: count the steps across a maze of `#` walls and `.` floor.
import std;
import os;

// How many steps there are from `start` to `goal`, or -1. A place is its
// offset in the maze's text, and the one below it is `stride` further on.
fn walk(maze: u8[:], stride: i64, start: i64, goal: i64) -> i64 {
    // Places are reached in order of how far they are, each of them once.
    var reached: i64[>..] = [start];
    maze[start] = '#';
    var at = 0;
    var steps = 0;
    while at < reached.len {
        let end = reached.len;
        while at < end {
            let place = reached[at];
            if place == goal { return steps; }
            for next in [place - 1, place + 1, place - stride, place + stride] {
                if maze[next] == '.' {
                    maze[next] = '#';
                    reached.push(next);
                }
            }
            at++;
        }
        steps++;
    }
    return -1;
}

fn main() {
    var maze: u8[>..] = [];
    read_stdin(maze);
    // The edges are wall, so the corners to walk between are one place in.
    let width = position(maze, '\n');
    guard width >= 0 else { exit(1); }
    let stride = width + 1;
    let steps = walk(maze, stride, stride + 1, maze.len - stride - 3);
    if steps < 0 { print("no way through"); } else { print(steps, " steps"); }
}
