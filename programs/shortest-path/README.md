# Shortest path

Finds how many steps it takes to cross a maze, from the top left to the bottom right. It looks at every place one step away, then every place two steps away, and so on, until one of them is the way out. Each place is filled in as it is reached, so that no one goes there twice. It measures a breadth-first search over a large array.

The input, on stdin, is a maze as wide and tall as the size, a line for each row of `#` for wall and `.` for floor, nearly a third of it wall, with walls all round. The walk starts one place in from the top left corner and ends one place in from the bottom right, and a step goes up, down, left or right. The program prints `S steps`, or `no way through`.

Each language reads the whole maze into one array of bytes, and a place is its offset in it, the one below it a line further on. C and Goose keep the places reached in one queue and count a step at the end of each distance, and the others keep a list of the places at each distance and make the next. Faun never changes the maze: filling a place in makes a new one.
