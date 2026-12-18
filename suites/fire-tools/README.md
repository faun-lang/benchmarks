# Fire tools

The tasks [Fire](https://github.com/justrach/firelang) times its command-line tools on in [`bench/scale_tools.py`](https://github.com/justrach/firelang/blob/main/bench/scale_tools.py), written here as plain programs: what `grep -c`, `awk` and `jq` do for each task, not drop-in tools. Each reads standard input and prints its answer.

| Program                  | Fire's task                       | As         |
| ------------------------ | --------------------------------- | ---------- |
| [grep-count](grep-count) | Count matching lines in 100 MB    | `grep -c`  |
| [column-sum](column-sum) | Sum a column from a 1 GB pipe     | `awk -F,`  |
| [json-names](json-names) | Extract 49,931 names from 1 MiB   | `jq -r`    |

Fire's other two tasks, finding 100,000 files and adding up their sizes, read a directory tree, which Faun's standard library cannot list yet, so they are not here.

Fire's text input repeats the same four ten-byte lines. Here the lines are drawn from a seed by [`inputs.py`](../../inputs.py)'s `rows`: a name and a number, some names holding `hot,` and some only beginning with `hot`, so that a match must be looked for. A size is a count of lines, about 12 bytes each, so 8,000,000 lines are about 100 MB and 80,000,000 about 1 GB. The JSON is Fire's: one object whose `items` each have one `name`, and a size is how many.

Fire times the 1 GB input piped from `cat`, and with the `cat`. Here it is a file on standard input, as every program's input is, and is read a piece at a time, as a pipe would be.

## License

The programs are under [this repo's license](../../LICENSE).
