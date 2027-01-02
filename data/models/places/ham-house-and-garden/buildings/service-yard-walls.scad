// The walls of the service yard of Ham House, with its gatepiers. Zero is the ground at the foot of the south wall. 
// Lengths are in metres. The axes are those of the house:
// x runs east along it, and y north. Lines, heights and piers are from the laser points.

use <openheritage-1.scad>

BRICK = "garden-brick";  COPING = "lichened-coping";  STONE = "stained-grey-stone";
THICK = 0.36;

// [height, [[x, y, ground], ...]]
WALLS = [
  [2.9, [[-15.0, -0.0, -0.02], [-2.5, -0.0, 0.04], [10.0, -0.0, -0.06], [22.4, -0.0, 0.04], [34.9, -0.0, -0.08]]]  /* back of the terrace, west of the house */,
  [2.8, [[-4.0, 59.6, 0.11], [9.5, 59.7, 0.42], [22.9, 59.7, 0.51], [36.4, 59.8, 0.14]]]  /* north of the service yard */
];

part("walls") for (w = WALLS) for (i = [0 : len(w[1]) - 2]) let (a = w[1][i], b = w[1][i + 1]) {
  material(BRICK) hull() for (p = [a, b]) translate([p[0], p[1], p[2] - 0.7]) cylinder(d = THICK, h = w[0] + 0.7, $fn = 8);
  material(COPING) hull() for (p = [a, b]) translate([p[0], p[1], p[2] + w[0]]) cylinder(d = THICK + 0.14, h = 0.1, $fn = 8);
  // a shallow pier where two lengths meet
  material(BRICK) translate([b[0], b[1], b[2]]) box([-0.3, -0.3, -0.7], [0.3, 0.3, w[0]]);
}

// from the drive into the service yard: brick piers under stone pineapples
part("yard-gates") translate([61.00, -178.20, -0.35]) for (x = [-71.2, -64.6]) translate([x - 1, 46.3 + 191.5, 0.55]) {
  material("old-red-brick") for (i = [0 : 6]) let (w = i % 2 ? 0.45 : 0.5) box([-w, -w, i * 0.5 - (i == 0 ? 0.6 : 0)], [w, w, i * 0.5 + 0.48]);
  material("old-red-brick") box([-0.44, -0.44, 0], [0.44, 0.44, 3.5]);
  material(STONE) { box([-0.62, -0.62, 3.48], [0.62, 0.62, 3.72]); translate([0, 0, 3.7]) turned([[0.3, 0], [0.14, 0.1], [0.14, 0.18], [0.3, 0.3], [0.35, 0.55], [0.28, 0.85], [0.12, 1.05], [0, 1.12]], sides = 12); }
}
