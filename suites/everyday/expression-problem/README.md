# The expression problem

Builds a large expression, then counts, evaluates and simplifies it. There are three kinds of expression and three things to do with each, and a language has to group that code one way or the other.

Faun, Rust, Zig, C and Goose group it by what is done. A new operation is one new function, but a new kind means a case in every function, which Faun's, Rust's, Zig's and Goose's compilers point out. Go groups it by kind. A new kind is one new type, but a new operation means a method on every type. Being able to add either without touching what is there is called the expression problem, and neither way solves it. The size is the expression's depth, and each level doubles it. Goose builds each tree in an array of its own, its nodes linked by offsets, where the others allocate each node.

C++ came to this suite after this program, which has none yet.
