# Five-body

Steps the Sun and the four giant planets under gravity by a simple symplectic integrator, and prints the system's energy after, in billionths. It measures a tight floating-point loop over a few records, with a square root in each pair. It is hbench's `02_nbody`, the benchmarks game's [n-body](../../benchmarks-game/n-body) as hbench writes it, printing the energy only at the end.

The size is the number of steps; hbench's is 20,000,000. C, Rust, Go and Zig keep the bodies in an array of records and update them in place. Faun keeps them in a list of records and builds each step's anew, pairing each body with every one after it through `map_accum`, as this repo's other n-body does.
