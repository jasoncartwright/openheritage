// The stone edge of the pond in front of the Palm House, its vases, and the great vase at the end of the Broad Walk.
// Lengths are in metres. Zero is the walk beside the pond, 5.7 m above sea level, on the axis of the Palm House: x goes away
// from the house, across the walk, and y goes along it. The line of the wall is from OpenStreetMap, and the laser survey agrees.

use <openheritage-1.scad>

WATER = -1.3;
// The wall, walking with the pond on the left
WALL = [[30.6, 56.1], [10.1, 56], [9.9, 53.6], [8.9, 50.6], [7.2, 48.4], [5.2, 46.7], [2.5, 45.5], [-0.3, 45.2], [-0.1, 4.1], [2.6, 4], [2.7, -3.4],
  [0, -3.4], [0.2, -44.5], [4.2, -45.2], [7.5, -47.3], [9.9, -50.8], [10.9, -54.9], [29.8, -54.9]];
// Where the vases stand. A photograph shows one on each corner and others between them; how far apart those are is a guess
VASES = concat([for (y = [4.1, 14.4, 24.7, 35, 45.2]) [-0.25, y]], [for (y = [-3.4, -13.7, -24, -34.3, -44.5]) [-0.2, y]], [[10, 56.2], [20, 56.2], [10.8, -55.1], [20, -55.1]]);
MEDICI = [47.1, 80.4];

module vase(s = 1, flowers = true) scale(s) {
  material("portland-stone") {
    box([-0.42, -0.42, -0.2], [0.42, 0.42, 0.12]);
    box([-0.31, -0.31, 0.1], [0.31, 0.31, 0.55]);
    box([-0.36, -0.36, 0.53], [0.36, 0.36, 0.63]);
    translate([0, 0, 0.62]) turned([[0.26, 0], [0.24, 0.06], [0.12, 0.14], [0.11, 0.3], [0.2, 0.38], [0.4, 0.46], [0.47, 0.6], [0.45, 0.76], [0.58, 0.82], [0.58, 0.87], [0.3, 0.84]], sides = 16);
  }
  if (flowers) {
    material("climbing-leaves") translate([0, 0, 1.48]) scale([1, 1, 0.55]) sphere(0.42, $fn = 9);
    material("red-paint") for (a = [0 : 51.5 : 340]) rotate(a) translate([0.28 + 0.06 * cos(3 * a), 0, 1.72 + 0.07 * sin(5 * a)]) sphere(0.075, $fn = 5);
  }
}

module line(from, to) for (i = [0 : len(WALL) - 2]) let (a = WALL[i], b = WALL[i + 1], d = b - a, l = norm(d), n = [d[1], -d[0]] / l)
  hull() for (p = [a, b]) translate([p[0] + n[0] * (from + to) / 2, p[1] + n[1] * (from + to) / 2, 0]) cylinder(r = (to - from) / 2, h = 1, $fn = 8);
material("stained-grey-stone") translate([0, 0, WATER - 0.8]) scale([1, 1, 2.15]) line(-0.25, 0.3);
material("portland-stone") translate([0, 0, 0.02]) scale([1, 1, 0.16]) line(-0.32, 0.42);
for (v = VASES) translate([v[0], v[1], 0.15]) vase();

// The landing that stands out into the pond
material("york-stone") box([-0.3, -3.3, -0.3], [2.6, 4, 0.06]);

// The Medici vase in its round bed, edged with carved stone
translate([MEDICI[0], MEDICI[1], 0]) {
  material("pale-golden-stone") {
    difference() { cylinder(r = 3.9, h = 0.34, $fn = 40); translate([0, 0, 0.1]) cylinder(r = 3.55, h = 1, $fn = 40); }
    box([-0.5, -0.5, 0.1], [0.5, 0.5, 0.9]);
    translate([0, 0, 0.9]) turned([[0.36, 0], [0.3, 0.1], [0.16, 0.22], [0.16, 0.34], [0.42, 0.5], [0.56, 0.68], [0.5, 0.95], [0.78, 1.14], [0.8, 1.22], [0.4, 1.18]], sides = 20);
  }
  material("bare-earth") cylinder(r = 3.6, h = 0.28, $fn = 30);
  material("climbing-leaves") for (a = [0 : 24 : 359]) rotate(a) translate([2 + 0.8 * cos(a * 3), 0, 0.3]) scale([1, 1, 0.8]) sphere(0.42, $fn = 6);
  material("red-paint") for (a = [0 : 15 : 359]) rotate(a) translate([2.9 + 0.25 * cos(a * 5), 0, 0.4]) sphere(0.13, $fn = 5);
}
