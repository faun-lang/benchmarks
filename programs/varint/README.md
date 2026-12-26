# Signed varints

Writes signed integers into one stream of bytes, then reads them back. It measures packing and unpacking values whose lengths vary from one to five bytes. It takes the ZigZag varints from the [Blood Protobuf benchmark](https://github.com/anomalyco/blood-benchmarks/tree/a093f1b164ce82a11b5e2d418816631dace3a19e/benches/proto) and leaves out the message schema, tags and other fields.

The argument is the number of integers. Start with s = 1. For each integer set `s = s * 48271 % 2147483647`, `w = 1 << (1 + s % 31)` and `x = s % w - w / 2`. Encode x as `2 * x` if nonnegative, otherwise `-2 * x - 1`. Append the low seven bits at a time, least significant group first, shifting right by seven until nothing remains. Set the high bit of each byte except the last of each number. Zero takes one byte.

Read the whole stream back in order, joining the groups up to each byte with its high bit clear. Decode a value v as `v / 2` if even and `-(v / 2) - 1` if odd, using integer division. Print the number of bytes, the sum of the bytes and the sum of the decoded integers on one line separated by spaces.

C allocates the upper bound of five bytes per integer with `malloc`. C++ appends to a `std::vector`. Rust pushes bytes onto a `Vec`. Go appends to a slice. Zig appends to a `std.ArrayList`. Goose pushes bytes onto a grow-only array. Blood lends a `Vec` to a function that appends each number's bytes. Faun folds the indices into a generator state and a list of bytes, then folds the bytes into a decoder record and sums them in a pass of their own. Roc appends each group to a list of bytes and sums the bytes as it decodes them in a second loop.
