# DeltaBlue

Are We Fast Yet's DeltaBlue: an incremental constraint solver, which adds and removes constraints one at a time and keeps a plan of which to run when a variable changes. It runs a chain of equalities and a set of scaled pairs. It measures calls that differ by the kind of constraint, and many small objects pointing at each other.

The size is the length of the chain and the number of pairs. `main.c` switches on a constraint's kind, `main.go` calls through an interface with a type for each kind, and `main.rs` matches on an enum, its variables and constraints in vectors that name each other by index. Faun does as Rust does, with a sum for the constraints, and returns the planner changed from each step. A strength is its number, where AWFY looks it up by name in a dictionary. Goose does as Rust does, with an enum for the constraints, since the solver recurses and Goose keeps no reference stored inside a recursion; a variable's constraints are a run of a slice pool.
