# N-body

Simulates the Sun and the four largest planets pulling on each other, a hundredth of a year at a time. It measures floating-point arithmetic on a handful of small records. After the benchmarks game's [n-body](https://benchmarksgame-team.pages.debian.net/benchmarksgame/description/nbody.html).

The argument is the number of steps. The bodies start where the game puts them, with velocities given per day and scaled by 365.24, masses given in solar masses and scaled by `4π²`, and the Sun set moving so that the system's momentum is zero. In a step each pair of bodies, in order, changes both velocities by the other's mass times `0.01 / distance³` times their separation, and then every body moves by `0.01` times its velocity. The program prints the system's energy before and after, to nine decimal places, which stays almost the same when the arithmetic is right.

Every language does the same operations in the same order, so that every language prints the same digits; Go rounds each product with `float64(…)` so that it is not fused with a sum. C, C++, Rust, Go, Zig and Goose change an array of five records in place. In Faun the bodies never change: a step builds a new list of bodies, each pair's pull returning both bodies anew.
