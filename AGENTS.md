# Benchmarks

Read [README.md](README.md) and [METHODOLOGY.md](METHODOLOGY.md#rules-for-programs) before adding or changing a program.

## Keep it small

Consolidate and simplify. Prefer fewer commands, scripts and recipes. When two pieces of tooling do the same job, delete one rather than keep both: something deleted and then missed is cheap to add back, and bespoke tooling is not cheap to keep.

## Layout

A program is `suite/program`: a folder in [`suites`](suites), listed in that suite's `suite.toml`. Languages are defined once, in [`languages.toml`](languages.toml), and playlists in [`playlists.toml`](playlists.toml) are views over the suites, never folders. Keep `suites/benchmarks-game/<name>/main.fn` and `main.c` where they are: Faun's ratchet reads them from here. Faun's site and its compiler history read `suites/everyday` (each program's `README.md` and `main.fn`, and the topics in `suite.toml`) and import `bench.py`, from a read-only copy of this repo, so keep that layout and what `bench.py` exports, and keep importing it free of writes.

## Writing Faun

Read Faun's language docs at the revision `flake.lock` pins, not a local checkout, which may be behind or ahead of it.

- A program's central type owns its operations in its `.( … )` block, so callers write `Tree.new(depth)` and `tree.len()`, not loose top-level functions.
- Name things as `notes/forms/naming.md` does: `new`, `len`, `to_x`, `from_x`.
- Use the standard library before writing a helper. Code that several programs share goes in [`lib`](lib).
- Write the program plainly. Where it is slow, the compiler is what should change: report the gap rather than work around it in the program.
- Handle a missing or malformed argument however reads simplest: a default, exiting 0, or exiting with an error. Programs need not agree, since the harness always passes one.
- Keep the header comment to a few lines. The README has the detail.
