# JSON parse

Writes an array of n records as JSON text, then parses it by recursive descent, counting the objects, the bytes of the strings and the trues, and summing the integers and the decimals, in hundredths. It measures scanning bytes, branching on each, and recursion. [The formats suite's json](../../formats/json) and [Are We Fast Yet's](../../are-we-fast-yet/json) build trees of what they parse.

The size is the number of records; hbench's is 100,000. C, Rust, Go and Zig write the text into one buffer and parse it with a record of the position and counts that the parser changes through a pointer. Faun builds each record as a string with splices and appends its bytes to the document, and passes the parser's record of position and counts through functions that return it, using `Int` for the sums.
