# Walk the maze one breadth-first layer at a time.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	var $maze = Stdin.read_to_end!()?
	width = $maze.find_first_index(|x| x == 10)? + 1
	start = width + 1
	goal = $maze.len() - width - 3
	$maze = $maze.set(start, '#')?
	var $front = [start]
	var $steps = 0.U64
	while !$front.is_empty() {
		if $front.contains(goal) {
			return Stdout.line!("${$steps.to_str()} steps")
		}
		var $next = []
		for i in $front {
			for j in [i - width, i + width, i - 1, i + 1] {
				if $maze.get(j)? == '.' {
					$maze = $maze.set(j, '#')?
					$next = $next.append(j)
				}
			}
		}
		$front = $next
		$steps = $steps + 1
	}
	Stdout.line!("no way through")
}
