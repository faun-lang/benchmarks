# Nqueens

Counts the ways to place n queens on an n by n board so that none attacks another, by extending every partial placement one row at a time. A placement is a linked list of queens that shares its tail with the placement it extends, so it measures many small allocations and short lists walked again and again. After Koka's [nqueens](https://github.com/koka-lang/koka/blob/dev/test/bench/koka/nqueens.kk).

The argument is the board's size n. The program starts from the one empty placement and, n times, replaces every placement by each placement one queen longer: for each column from 0 to n - 1 where the new queen shares no column and no diagonal with a queen already placed, a new queen in that column on top of the placement. It prints the number of placements left after the last row.

C, C++, Go, Rust and Zig allocate each queen on its own: with `malloc`, with `std::make_shared`, with `&queen{}`, in an `Rc` and from Zig's general allocator. C and Zig free none of them, since every placement shares its queens with others, C++ and Rust count references and Go collects. C keeps a row's placements in a linked list, the others in a growable array. Goose keeps every queen in one array and every row's placements, one row after another, in a second. In Faun a placement is a type of two cases, `Empty` and `Queen`, and a row's placements a list built by `flat_map`.
