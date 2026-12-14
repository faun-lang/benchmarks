# Spectral norm

Finds the largest stretch of an endless matrix by multiplying a vector by its corner, over and over. It measures floating-point arithmetic, division above all, over long arrays.

The size is the length of the vector. The matrix is never stored: each entry is worked out from its row and column when it is needed.
