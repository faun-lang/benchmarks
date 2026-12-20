# Hashmap

Puts keys into a hash table that each language writes itself, open addressing with linear probing, deletes half of them, leaving tombstones, puts in more, and looks them all up. The table starts at 16 slots and doubles when seven tenths of them are used, so it measures random reads and writes in arrays that outgrow the caches, and the table's growth. After hbench's [Hashmap](https://github.com/hlangdev/hbench/tree/5dae7ac/benchmarks/07_hashmap).

The argument is n. The keys are 64-bit numbers, hashed by SplitMix64's finalizer, and key k's value is 2k. The program puts the keys 0 to n − 1, deletes the even ones, puts n to n + n/2 − 1, then looks up 0 to n + n/2 − 1 and prints how many it found and the sum of their values. A slot is empty, full or deleted; a probe passes deleted slots, a deleted slot stays used until the table grows, and growing puts the full slots into a table of twice the size.

C and Go keep a slot as a record of key, value and state, Rust and Goose as an enum with the key and value in its full variant, and Zig as a tagged union; C allocates the slots with `calloc`, Rust in a `Vec`, Go with `make`, Zig from its general allocator, and Goose in a growable array that a larger one is copied over. Faun keeps the slots as a list of a sum type, updated in place with `set`, and builds a grown table by folding over the old one's slots.
