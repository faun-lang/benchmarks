# Shortest path

Finds how many steps it takes to cross a maze, from the top left to the bottom right. It looks at every place one step away, then every place two steps away, and so on, until one of them is the way out. Each place is filled in as it is reached, so that no one goes there twice.

The size is how wide and tall the maze is. Nearly a third of it is wall. C++ reads the maze whole from `std::cin`, which by default stays in step with C's `stdio` and so takes its characters one call at a time.
