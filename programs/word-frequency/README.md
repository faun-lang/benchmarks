# Word frequency

Counts the words of a text, accented ones among them, and prints the twenty most frequent. It measures strings, a map keyed by them, and a sort.

The argument is the number of words in the text, read on standard input, where a few words are very common and most are rare, as in real writing, with capitals and punctuation between them. A word is a run of letters, and any byte past ASCII counts as one. Only plain letters have their case ignored, so that every program does the same whatever its standard library knows of case past ASCII. The program prints `N words`, N the number of different words, then the twenty most frequent, each as its count, a tab and the word: the most frequent first, and words as frequent in the order of their bytes.

C and C++ read a character at a time and keep only the words they have counted: C in a hash table of its own, open addressing with linear probing by FNV-1a, and C++ in a `std::unordered_map`, which allocates a node for each word. The others read the whole text first, which shows in their memory. Rust, Go, Zig and Goose put the whole text's plain letters in lower case and count each word as a slice of it, Go copying each new word into a string for its key. Faun makes a list of the words, each in lower case, and counts them with `Map.counted`.
