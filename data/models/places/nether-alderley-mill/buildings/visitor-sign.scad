// The visitors' sign at the edge of the lay-by. Lengths are in metres, and zero is the grass at its foot.
// Sizes are from one photograph of 2019, good to about 20 cm. What it says is not drawn.

use <openheritage-1.scad>

WIDE = 0.9;
TALL = 1.3;

material("weathered-log") for (x = [-1, 1]) box([x * WIDE / 2 - 0.05, -0.05, -0.5], [x * WIDE / 2 + 0.05, 0.05, TALL]);
material("dark-timber") box([-WIDE / 2, -0.03, 0.45], [WIDE / 2, 0.03, TALL - 0.05]);
