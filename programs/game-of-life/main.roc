# Evolve a grid of cells on a torus.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $grid = []
	for! item in Stdin.lines() {
		$grid = $grid.append(item?.to_utf8().map(|b| b == '#'))
	}
	for _ in 0..<n {
		$grid = generation($grid)
	}
	for row in $grid {
		Stdout.write_bytes!(
			row.map(
				|live| if live {
					'#'
				} else {
					'.'
				},
			).append(10),
		)?
	}
	Ok({})
}

generation : List(List(Bool)) -> List(List(Bool))
generation = |grid| grid.map_with_index(
	|row, y|
		row.map_with_index(
			|alive, x| {
				offsets = [(0, 0), (1, 0), (2, 0), (0, 1), (2, 1), (0, 2), (1, 2), (2, 2)]
				count = offsets.count_if(
					|(dx, dy)| {
						other = grid.get_wrap(y + grid.len() + dy - 1).ok_or([])
						other.get_wrap(x + row.len() + dx - 1).ok_or(False)
					},
				)
				count == 3 or (count == 2 and alive)
			},
		),
)
