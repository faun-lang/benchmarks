# Libraries

Each folder compares one Faun library with the Rust crate people use for the same work. The programs in [`programs`](../programs) use nothing outside a language's standard library, so these are kept apart: they are not on the site, and `just bench` does not run them.

```console
$ python3 libraries/run.py               # every library
$ python3 libraries/run.py json          # one
$ python3 libraries/run.py json/numbers  # one case
$ python3 libraries/run.py --check       # only compare what they print
```

This needs `faun` and `cargo`, and the Faun library checked out beside this repository, as each `main.fn` imports it. `--library CHECKOUT` measures another copy of it, to compare two versions. The figures are the least of a few runs. Instructions are left out where the processor's counters cannot be read.

Faun optimizes a program and the libraries it imports together. Rust's packages are built with link-time optimization, so that its crates are too. They end on a panic without unwinding, as Faun's programs do on a crash. The programs in [`programs`](../programs) use no other packages, and are built without it.

## Adding a library

A folder holds:

- **`README.md`**, what each case does.
- **`main.fn`**, and a Cargo package of the same program, with its `Cargo.lock`. Each takes a case's name and a number of rounds as arguments and its input on standard input, and prints a result that depends on every round. Both must print the same.
- **`cases.toml`**: `library`, the path of the library's checkout as `main.fn` writes it, and a table for each case. A case has `rounds`, and either `input`, a file in the folder, or `generate`, a command run there that prints the input.

Both programs are written as [STYLE.md](../STYLE.md) says, by someone who has read the library's documentation and has not timed anything.
