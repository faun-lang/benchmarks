# Strlist

Makes a text of words of 3 to 20 letters, splits it into a list of them, and adds up each word's length and first and last letters four times. It measures a list of strings.

The size is how many words. `main.c` and `main.rs` copy each word into an allocation of its own. `expert.c` keeps where each word starts and ends in the text, and `expert.rs` a slice of it. Faun's `split` returns strings of their own. Zig copies each word, as `main.c` does.
