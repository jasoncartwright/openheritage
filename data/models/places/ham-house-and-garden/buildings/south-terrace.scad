// The south terrace of Ham House. Lengths are in metres, and zero is the gravel at the head of the middle steps.
// The axes are those of the house: x runs east along it, and y north.
// The wall, the steps and the levels are from the laser points, and the rest from photographs.

use <openheritage-1.scad>

WEST = -75.5;  EAST = 76.3;      // the ends of the wall
LOW = -1.3;                      // the gravel below
FACE = -0.35;                    // the front of the wall
STAIR = 1.95;                    // half the width of the middle steps
TREAD = 0.36;  STEPS = 8;
COPING = "weathered-stone";

module flight(half) {
  for (i = [0 : STEPS - 1]) material("worn-flags") box([-half, FACE - (i + 1) * TREAD, LOW - 0.4], [half, 0.1, -0.06 - (i + 1) * (-LOW / (STEPS + 1))]);
  for (s = [-1, 1]) {
    material("garden-brick") hull() { box([s * (half + 0.2) - 0.2, FACE, LOW - 0.4], [s * (half + 0.2) + 0.2, 0, 0.2]); box([s * (half + 0.2) - 0.2, FACE - STEPS * TREAD, LOW - 0.4], [s * (half + 0.2) + 0.2, FACE - STEPS * TREAD + 0.5, LOW + 0.55]); }
    material(COPING) hull() { box([s * (half + 0.2) - 0.26, FACE, 0.2], [s * (half + 0.2) + 0.26, 0, 0.3]); box([s * (half + 0.2) - 0.26, FACE - STEPS * TREAD - 0.05, LOW + 0.55], [s * (half + 0.2) + 0.26, FACE - STEPS * TREAD + 0.5, LOW + 0.65]); }
  }
}

// A tall terracotta jar with two handles
module jar() material("clay-pot") {
  turned([[0.2, 0], [0.24, 0.05], [0.3, 0.3], [0.33, 0.52], [0.29, 0.66], [0.25, 0.7], [0.34, 0.76], [0.34, 0.82], [0.26, 0.82], [0.22, 0.6], [0, 0.6]], sides = 14);
  for (s = [-1, 1]) for (t = [[0.32, 0.5, 0.42, 0.6], [0.42, 0.6, 0.33, 0.74]]) bar([s * t[0], 0, t[1]], [s * t[2], 0, t[3]], 0.05);
}

part("wall") {
  for (r = [[WEST, -STAIR], [STAIR, EAST]]) {
    material("garden-brick") box([r[0], FACE, LOW - 0.4], [r[1], 0.05, 0.0]);
    material(COPING) box([r[0], FACE - 0.06, 0.0], [r[1], 0.12, 0.13]);
  }
}
part("steps") { flight(STAIR); translate([WEST - 1.6, 0, 0]) flight(1.2); translate([EAST + 1.6, 0, 0]) flight(1.2); }

part("jars") {
  for (s = [-1, 1]) {
    for (i = [0 : 11]) translate([s * (5.5 + i * 6.1), -0.12, 0.13]) { jar(); material("hedge") translate([0, 0, 0.84]) scale([1, 1, 0.7]) sphere(r = 0.26, $fn = 8); }
    translate([s * (STAIR + 0.2), -0.12, 0.28]) jar();
  }
}

// What grows along the foot of the wall, and the yew spires along the back of the terrace
part("planting") {
  for (s = [-1, 1], i = [0 : 44]) let (x = s * (2.9 + i * 1.62)) translate([x, FACE - 0.55 - 0.12 * sin(i * 77), LOW]) {
    material(i % 3 == 0 ? "hedge" : i % 3 == 1 ? "loose-leaves" : "climbing-leaves") scale([0.72 + 0.1 * sin(i * 131), 0.45, 0.42 + 0.14 * sin(i * 59)]) translate([0, 0, 0.5]) sphere(r = 1, $fn = 8);
  }
  for (x = concat([for (i = [0 : 8]) 27.5 + i * 5.6], [for (i = [0 : 8]) -27.5 - i * 5.6])) translate([x, x > 0 ? 9.7 : 11, 0]) clipped_cone(3.3, 0.42, blunt = 0.12, plant = "yew-hedge", sides = 10);
}
// Seats on the terrace, facing the lawns
part("seats") for (x = [-17.3, 17.3, -34, 34]) translate([x, 10.2, 0]) material("grey-boards") {
  box([-0.95, -0.55, 0.4], [0.95, 0, 0.45]); for (z = [0.55 : 0.14 : 0.95]) box([-0.95, -0.03, z], [0.95, 0.02, z + 0.1]);
  for (s = [-0.9, 0, 0.9]) { box([s - 0.04, -0.06, -0.1], [s + 0.04, 0.02, 1.05]); box([s - 0.04, -0.53, -0.1], [s + 0.04, -0.46, 0.65]); box([s - 0.03, -0.55, 0.62], [s + 0.03, 0, 0.67]); }
}
