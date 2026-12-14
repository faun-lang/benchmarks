# K-nucleotide

Reads a DNA sequence and counts how often each run of bases occurs, for runs of seven lengths. It measures a hash map under load.

The size is that of the generated DNA file. Each run is packed into a 64-bit key, two bits a base. C has no hash map, so it uses klib's `khash.h`, with a cheap hash function of its own. The others use their standard map and its default hash, which is slower and safer.
