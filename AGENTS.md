# Benchmarks

Read [README.md](README.md) and [STYLE.md](STYLE.md) before adding or changing a program.

## Keep it small

Consolidate and simplify. Prefer fewer commands, scripts and recipes. When two pieces of tooling do the same job, delete one rather than keep both: something deleted and then missed is cheap to add back, and bespoke tooling is not cheap to keep.

## Every language alike

A language is defined once, in [`languages.toml`](languages.toml), with its compiler from the flake's default shell. No script, recipe, test or page names one: what a language needs, such as a build's variables, goes in its entry, and the code reads it from there. Docs speak of each language as of the others, and a program's README says how each language's program differs.

## Data, not prose

The site shows data and lets the reader draw the conclusions. A mark that needs explaining gets a line in the site's one folded key, not a sentence on the page. No doc or template holds a count, a version or a figure that changes when a program, language or measurement does: leave it out, or have the code write it.

## Layout

A program is a folder in [`programs`](programs), its `program.toml` naming its origin, from [`origins.toml`](origins.toml), and its patterns, from [`patterns.toml`](patterns.toml). Patterns are views over the programs, never folders, and an origin's folder in [`origins`](origins) holds only its license.

Other repositories read this one from a read-only copy, as a flake input. faun-lang/faun's ratchet reads `programs/<name>/main.fn` and `main.c`. faun-lang/faun-lang.org reads the programs whose origin is `everyday` (each one's `README.md`, source and `program.toml`, and `patterns.toml`), and imports `bench.py` and `highlight.py`. Its pages use `base.css`, `theme.js` and `fonts` from [`site/static`](site/static), so what both sites show is styled there once. Keep those paths and what the modules export, and keep importing them free of writes.

## Writing a program

Follow [STYLE.md](STYLE.md) when adding, changing or reviewing one. "It is faster" is not a reason to change a program.
