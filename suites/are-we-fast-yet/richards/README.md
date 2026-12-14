# Richards

Are We Fast Yet's Richards: an operating system's scheduler, simulated, with an idle task, a worker, two handlers and two devices passing eight packets between them until every task waits. It measures calls through a task's own function, small objects linked to each other, and fields read and written.

The size is how many times the simulation runs; each run queues 23246 packets and checks that count and the 9297 holds. `main.c` follows AWFY's C++ with a function pointer and a private record for each task, and `main.go` with a closure over its record. `main.rs` keeps tasks and packets in vectors that name each other by index, and a task's record is an enum it matches on. Faun does as Rust does, with a sum for the records, and returns the scheduler changed from each step. In every language, each run's counts go on from the last one's, since a run that is the same expression every time is worked out once.
