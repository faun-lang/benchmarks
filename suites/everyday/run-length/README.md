# Run-length encoding

Shortens each line by writing a run of one letter as the letter and how many there are, so `aaab` becomes `a3b1`. It shows walking through text a stretch at a time.

The size is the number of lines. C++ reads each line with `std::getline` from `std::cin`, which by default stays in step with C's `stdio` and so takes its characters one call at a time; that, not the encoding, is most of its time.
