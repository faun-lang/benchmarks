# Shapes

Reads a shape from each line, such as `rectangle 2 5`, and adds up their areas. A shape is one of three kinds, and a line that isn't one is an error to count, not a crash.

The size is the number of lines. One in a hundred is malformed. C++ reads each line with `std::getline` from `std::cin`, which by default stays in step with C's `stdio` and so takes its characters one call at a time; that is most of its time.
