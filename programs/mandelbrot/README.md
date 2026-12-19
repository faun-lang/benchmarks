# Mandelbrot

Draws the Mandelbrot set on a square grid as a PBM bitmap, eight pixels to a byte. A pixel is set where its point stays within two of zero for fifty steps. It measures floating-point arithmetic in a tight loop that can stop early.

The size is the width and height of the grid. Faun first checks whether a point lies in the two largest bulbs, which never escape, and walks only the rest.
