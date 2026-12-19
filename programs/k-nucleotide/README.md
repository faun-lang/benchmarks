# K-nucleotide

Reads a DNA sequence and counts how often each run of bases occurs, for runs of seven lengths, each length in a hash map of its own. It measures a hash map under load. After the benchmarks game's [k-nucleotide](https://benchmarksgame-team.pages.debian.net/benchmarksgame/description/knucleotide.html).

The input, on standard input, is [fasta](../fasta)'s output for the argument; the program reads the bases of the record that `>THREE` starts, up to the next record or the end. For each `k` of 1, 2, 3, 4, 6, 12 and 18 it counts every run of `k` bases, overlapping, keyed by the bases two bits each, A, C, G and T being 0 to 3, so that the key rolls on a base at a time. For `k` of 1 and then 2 it prints each run and its share of all the runs of that length as a percentage to three decimals, the most frequent first and those as frequent in alphabetical order, and an empty line. Then it prints how often each of `GGT`, `GGTA`, `GGTATT`, `GGTATTTTAATT` and `GGTATTTTAATTTATAGT` occurs, a tab and the run.

C has no hash map, so it has a small one of its own, open addressing with linear probing and the game's hash of `key ^ key >> 7`. Rust, Go, Zig and Goose use their standard maps with their default hashes, and Faun its `Map`, which never changes: each count builds a new map, reusing the old one's storage where nothing else holds it.
