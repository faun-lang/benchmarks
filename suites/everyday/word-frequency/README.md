# Word frequency

Counts the words of a text, accented ones among them, and prints the twenty most frequent. It measures strings, a map keyed by them, and a sort.

A word is a run of letters, and any character past ASCII counts as one. Only plain letters have their case ignored, so that every program does the same whatever its standard library knows of case past ASCII. The size is the number of words in the generated text, where a few words are very common and most are rare, as in real writing. C reads a character at a time and keeps only the words it has counted. The others read the whole text first, which shows in their memory.

C++ came to this suite after this program, which has none yet.
