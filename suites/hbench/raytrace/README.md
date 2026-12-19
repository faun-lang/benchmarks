# Raytrace

Traces a ray through each pixel of an n-by-n image of six spheres over a checkered plane, with a shadow ray, a highlight and up to four reflections, and prints the sums of the clamped colours, in hundredths. It measures floating-point arithmetic on small records and branches on what a ray hits.

The size is n; hbench's is 512. C, Rust, Go and Zig find the nearest hit by a loop over the spheres that writes it through pointers or returns a record. Faun returns a hit as `Result(Hit, [Missed])`, from a fold over the spheres keeping the nearest, and follows the bounces by recursion.
