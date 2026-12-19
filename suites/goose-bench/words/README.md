# Words

Makes a text from a vocabulary a tenth its size, splits it into words, and counts how often each appears. It measures a hash map with strings for keys. [word-frequency](../../everyday/word-frequency) reads a text instead.

The size is how many words. `main.c` uses a hash table of its own, open addressing by FNV-1a, and `main.rs` and Faun their standard maps, as Goose's program here uses its standard dictionary. `tuned.c` and `tuned.rs` write the table by hand, its keys being parts of the text. Zig uses its standard `StringHashMap`, its keys being parts of the text.
