# Correlation

Works out the correlation of each pair of a data set's columns: each column's mean and standard deviation, each value centred and scaled by them, then the sum of the products down each two columns. It measures sums over columns, square roots and division.

It is PolyBench's [datamining/correlation](https://sourceforge.net/projects/polybench/), with as many columns as rows. PolyBench's data, `i*j/m + i` at row i and column j, is a multiple of the row's number in every column, so every correlation it gives is 1; here a value is `(i*j + round) mod m` over m, which correlates its columns unevenly and gives the first one no deviation, so that PolyBench's case for a deviation near zero is taken too. Two rounds; the checksum is of the correlation matrix, in millionths.

C, Rust, Go, Zig and Goose keep the data in one array, as PolyBench does. Faun turns the data into its columns, maps each pair to the sum of their products, and builds the matrix from those, each pair worked out once.
