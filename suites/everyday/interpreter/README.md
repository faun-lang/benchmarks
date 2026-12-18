# Interpreter

Parses a small Lisp program into trees and runs it by walking them. The Lisp program adds up how many numbers below each number share no factor with it. This measures branches, pattern matching and function calls.

The size is the number the Lisp program counts to. Each call's arguments go where the language would plainly put them: on the stack in C, on one stack that every call shares in Goose, and in a new list in the others. Goose keeps the trees in one array, each node linked to its parts by offsets.

C++ came to this suite after this program, which has none yet.
