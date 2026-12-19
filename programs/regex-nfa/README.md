# Regex NFA

Matches n generated log lines of 64 letters, most with an entry such as `err42:shddx3f` written into them, against `.*(err|warn)[0-9]+:[a-z]+(dx|vk)[0-9a-f]+`, by stepping a 29-state Thompson NFA's set of states over each byte, and prints how many match and a hash of which. It measures a small state machine dispatching on each instruction.

The size is the number of lines; hbench's is 400,000. C, Rust, Go and Zig keep the program as an array of instructions, follow its splits and jumps with a stack of 64, and mark the states visited for each byte with a generation number. Faun keeps the program as a list of a sum type, follows splits and jumps by recursion, rebuilds the sets of states as lists for each byte, and carries the generation numbers in a list of `U32` from line to line, as C does.
