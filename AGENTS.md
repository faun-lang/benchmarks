# Benchmarks

Read [README.md](README.md) and [METHODOLOGY.md](METHODOLOGY.md#rules-for-programs) before adding or changing a program.

## Keep it small

Consolidate and simplify. Prefer fewer commands, scripts and recipes. When two pieces of tooling do the same job, delete one rather than keep both: something deleted and then missed is cheap to add back, and bespoke tooling is not cheap to keep.

## Every language alike

A language is defined once, in [`languages.toml`](languages.toml), with its compiler from the flake's default shell. No script, recipe, test or page names one: what a language needs, such as a build's variables, goes in its entry, and the code reads it from there. Docs speak of each language as of the others, and a program's README says how each language's program differs.

## Layout

A program is a folder in [`programs`](programs), its `program.toml` naming its origin, from [`origins.toml`](origins.toml), and its patterns, from [`patterns.toml`](patterns.toml). Patterns are views over the programs, never folders, and an origin's folder in [`origins`](origins) holds only its README and license.

Other repositories read this one from a read-only copy, as a flake input. faun-lang/faun's ratchet reads `programs/<name>/main.fn` and `main.c`, its site reads the programs whose origin is `everyday` (each one's `README.md`, source and `program.toml`, and `patterns.toml`), and its site and compiler history import `bench.py`, `inputs.py` and `highlight.py`. Keep those paths and what the modules export, and keep importing them free of writes.

## Writing a program

- Use the language's standard library before writing a helper. A program is one file in each language: code that several programs share is written out in each.
- Write the program plainly, as its language's own people would. Where it is slow, let it be slow rather than work around the language or its compiler.
- Handle a missing or malformed argument however reads simplest: a default, exiting 0, or exiting with an error. Programs need not agree, since the harness always passes one.
- Open each source with a one-line comment. The README has the detail.
- Let each file stand on its own, so that a change to one language's program or a new language touches nothing else. A source's comments say why, in its own language's terms, and never mention another language's program. A README's last paragraph gives each language a sentence of its own, beginning with the language's name and saying what its program does where the languages differ, never "the others" or "as Rust does". Neither a README nor a source quotes a measure, such as a time, a size or how one language compares with another: the results and the site have those.
