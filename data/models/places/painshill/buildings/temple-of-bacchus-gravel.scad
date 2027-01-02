use <openheritage-1.scad>

// The gravel round the Temple of Bacchus, in the axes of the temple, and with the same zero. A band runs all round it, and is wider in
// front, where the path comes up to the steps. Measured in photographs of 2018 and 2025.
SIDE = 5.5;
FRONT = -11.5;
PATH = 1.85;                 // half its width
END = -16;                   // as far as the photographs show
STEPS = -7.45;

// A thin sheet between four points, each [x, y, height]. It lies just under the first step and follows the lawn at its edges.
module sheet(points) hull() for (p = points) translate([p[0], p[1], p[2] - 0.15]) cylinder(r = 0.005, h = 0.15, $fn = 4);
module board(from, to) hull() for (p = [from, to]) translate([p[0], p[1], p[2] - 0.15]) box([-0.02, -0.02, 0], [0.02, 0.02, 0.16]);

LOW = 0.01;
LEFT = 0.03;
RIGHT = 0.09;                // beside the steps
CORNER = 0.05;               // at the front on the right
FAR = -0.07;
material("buff-gravel") {
  sheet([[-SIDE, FRONT, LEFT], [-PATH, FRONT, LEFT], [-4, STEPS, LOW], [-SIDE, STEPS, LEFT]]);
  sheet([[-PATH, FRONT, LEFT], [PATH, FRONT, LEFT], [4, STEPS, LOW], [-4, STEPS, LOW]]);
  sheet([[PATH, FRONT, LEFT], [SIDE, FRONT, CORNER], [SIDE, STEPS, RIGHT], [4, STEPS, LOW]]);
  sheet([[-PATH, END, FAR], [PATH, END, FAR], [PATH, FRONT, LEFT], [-PATH, FRONT, LEFT]]);
  // Along the sides and the back.
  sheet([[-SIDE, STEPS, 0.11], [-4.7, STEPS, 0.11], [-4.7, 4, 0.11], [-SIDE, 4, 0.11]]);
  sheet([[SIDE, STEPS, RIGHT], [4.7, STEPS, RIGHT], [4.7, 4, RIGHT], [SIDE, 4, RIGHT]]);
  for (s = [-1, 1]) sheet([[s * SIDE, 4, 0.11], [s * 4.7, 4, 0.11], [s * 4.7, 8, 0.05], [s * SIDE, 8, 0.05]]);
  sheet([[-4.8, 7.4, 0.05], [4.8, 7.4, 0.05], [4.8, 8, 0.05], [-4.8, 8, 0.05]]);
}
// Thin boards hold the edges in front.
material("timber") for (s = [-1, 1]) {
  board([s * SIDE, STEPS, s < 0 ? LEFT : RIGHT], [s * SIDE, FRONT, s < 0 ? LEFT : CORNER]);
  board([s * SIDE, FRONT, s < 0 ? LEFT : CORNER], [s * PATH, FRONT, LEFT]);
  board([s * PATH, FRONT, LEFT], [s * PATH, END, FAR]);
}
