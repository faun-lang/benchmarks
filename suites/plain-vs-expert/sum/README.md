# Sum

Fills a list with numbers below a thousand and adds them up eight times. It is the control: the data is flat in every language, so nothing here should favour one.

The size is how many numbers. `main.c` lets its array grow by doubling, and `expert.c` allocates it once at its final size. Rust collects an iterator of known length. Faun maps a list. Zig lets its list grow, as `main.c` does.
