# K-nucleotide

Reads a DNA sequence and counts how often each run of bases occurs, for runs of seven lengths. It measures a hash map under load.

The size is that of the generated DNA file. C, Zig and Faun pack each run into a 64-bit key, two bits a base. C has no hash map, so it uses klib's `khash.h`, with a cheap hash function of its own, and Zig its standard `AutoHashMap`, with the default hash. Rust keys its standard map by the run's bytes and Go by the run as a string, each with the default hash, which is slower and safer. Goose keys its standard `dictionary` by the run as a slice of the sequence, with its default hash, so no run is copied.
