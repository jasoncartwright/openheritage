// The burial aisle that shelters the stones. Lengths are in metres. Zero is the middle of the building, on the ground. x is out of
// the door, to about the east, and y is to about the north. Its official record says that it is 3 m square, which is the room.
// "Cameras" means measured in three photographs (commons-137370670, commons-13539875 and commons-202553950) whose cameras were
// fitted together. The size of the room gives the scale.

use <openheritage-1.scad>

ROOM = 1.5;                 // half of the room: the official record
OUTSIDE = [2.03, 2.1];      // half of its outside, along x and y: cameras, from the height of the walls
WALL = 1.85;                // cameras
GUTTER = 1.97;              // cameras
RIDGE = 3.35;               // cameras
RIDGE_LONG = 0.24;          // half of it, along y: cameras
OVER = 0.15;                // cameras
DOOR = [-0.39, 0.5, 1.55];  // from y to y, and its height: cameras
FLOOR = 0.1;                // a guess
HARL = "white-render";
LEAD = "pale-blue-render";  // new lead and zinc, which is pale grey-blue in every photograph

E = [OUTSIDE[0] + OVER, OUTSIDE[1] + OVER];

module prism(a, b, z) { linear_extrude(z) square([2 * a, 2 * b], center = true); }
module roof(lift = 0) polyhedron(
  [[-E[0], -E[1], GUTTER + lift], [E[0], -E[1], GUTTER + lift], [E[0], E[1], GUTTER + lift], [-E[0], E[1], GUTTER + lift], [0, -RIDGE_LONG, RIDGE + lift], [0, RIDGE_LONG, RIDGE + lift],
   [-E[0], -E[1], GUTTER - 0.06], [E[0], -E[1], GUTTER - 0.06], [E[0], E[1], GUTTER - 0.06], [-E[0], E[1], GUTTER - 0.06]],
  [[1, 0, 4], [2, 1, 4, 5], [3, 2, 5], [0, 3, 5, 4], [6, 7, 8, 9], [0, 1, 7, 6], [1, 2, 8, 7], [2, 3, 9, 8], [3, 0, 6, 9]]);

// The walls, hollow, with the doorway through the front
material(HARL) difference() {
  translate([0, 0, -0.5]) prism(OUTSIDE[0], OUTSIDE[1], WALL + 0.5);
  translate([0, 0, FLOOR]) prism(ROOM, ROOM, 3);
  box([ROOM - 0.1, DOOR[0], FLOOR - 0.05], [OUTSIDE[0] + 0.1, DOOR[1], DOOR[2]]);
}
material("worn-flagstone") box([-ROOM, -ROOM, FLOOR - 0.1], [ROOM, ROOM, FLOOR + 0.005]);
// The roof, hollow below, so that the stones show through the door
material("dark-slate") difference() { roof(); translate([0, 0, -0.14]) roof(); }
material("dark-timber") {
  for (s = [-1, 1]) {
    box([-OUTSIDE[0] - 0.05, s * (OUTSIDE[1] + 0.06) - 0.03, WALL - 0.12], [OUTSIDE[0] + 0.05, s * (OUTSIDE[1] + 0.06) + 0.03, GUTTER - 0.06]);
    box([s * (OUTSIDE[0] + 0.06) - 0.03, -OUTSIDE[1] - 0.09, WALL - 0.12], [s * (OUTSIDE[0] + 0.06) + 0.03, OUTSIDE[1] + 0.09, GUTTER - 0.06]);
  }
}
// Gutters
material("black-iron") for (s = [-1, 1]) {
  box([-E[0] - 0.05, s * E[1] - 0.05, GUTTER - 0.09], [E[0] + 0.05, s * E[1] + 0.05, GUTTER + 0.0]);
  box([s * E[0] - 0.05, -E[1] - 0.05, GUTTER - 0.09], [s * E[0] + 0.05, E[1] + 0.05, GUTTER + 0.0]);
}
// Lead on the hips and the ridge
material(LEAD) {
  for (x = [-1, 1], y = [-1, 1]) hull() {
    translate([x * E[0], y * E[1], GUTTER + 0.01]) rotate(x * y * 45) cube([0.24, 0.2, 0.03], center = true);
    translate([0, y * RIDGE_LONG, RIDGE]) rotate(x * y * 45) cube([0.24, 0.2, 0.03], center = true);
  }
  box([-0.14, -RIDGE_LONG - 0.1, RIDGE - 0.02], [0.14, RIDGE_LONG + 0.1, RIDGE + 0.035]);
}
// A skylight of three panes in each slope, set on the slates
module skylight(deep, long) {            // `deep` is from the ridge to the gutter, seen from above
  angle = atan((RIDGE - GUTTER) / deep);
  up = norm([RIDGE - GUTTER, deep]);
  translate([deep, 0, GUTTER]) rotate([0, angle - 90, 0]) rotate([0, 0, 90]) {
    // now x runs along the gutter, y out of the slates and z up the slope
    translate([0, 0, 0]) {
      material("black-iron") box([-0.5, -0.05, up * 0.22], [0.5, 0.05, up * 0.6]);
      material("window-glass") for (i = [-1 : 1]) box([i * 0.31 - 0.145, -0.06, up * 0.245], [i * 0.31 + 0.145, 0.06, up * 0.58]);
      material(LEAD) for (i = [-1.5 : 1.5]) box([i * 0.31 - 0.014, -0.075, up * 0.235], [i * 0.31 + 0.014, 0.075, up * 0.59]);
    }
  }
}
for (turn = [0, 180]) rotate(turn) skylight(E[0], E[1]);
for (turn = [90, 270]) rotate(turn) skylight(E[1] - RIDGE_LONG, E[0]);

// The door: an iron gate with wire mesh, which a visitor can see through
translate([OUTSIDE[0] - 0.14, 0, 0]) material("black-iron") {
  for (y = [DOOR[0], DOOR[1] - 0.05]) box([-0.02, y, FLOOR - 0.05], [0.03, y + 0.05, DOOR[2]]);
  for (z = [0.1, 0.47, 0.84, 1.19, 1.5]) box([-0.015, DOOR[0], z], [0.02, DOOR[1], z + 0.035]);
  for (z = [0.12, 0.86]) bar([0, DOOR[0] + 0.03, z], [0, DOOR[1] - 0.03, z + 0.66], 0.03);
  for (y = [DOOR[0] + 0.09 : 0.055 : DOOR[1] - 0.05]) box([0, y - 0.002, 0.1], [0.004, y + 0.002, 1.5]);
  for (z = [0.16 : 0.055 : 1.5]) box([0, DOOR[0] + 0.05, z - 0.002], [0.004, DOOR[1] - 0.05, z + 0.002]);
}
// The step
material("worn-flagstone") box([OUTSIDE[0] - 0.5, DOOR[0], -0.3], [OUTSIDE[0] + 0.05, DOOR[1], FLOOR - 0.04]);

// The two stone balls that once stood on the walls, now by the door
for (b = [[-0.82, 0.16, 4], [1.0, 0.165, 9]]) translate([OUTSIDE[0] + 0.24, b[0], 0]) {
  material("gravestone") { translate([0, 0, 0.26]) sphere(r = b[1], $fn = 20); translate([0, 0, -0.2]) turned([[0.14, 0], [0.13, 0.2], [0.06, 0.3], [0.07, 0.34]], 10); }
}
// The blue and grey sign beside the door
translate([OUTSIDE[0], 0.64, 0]) {
  material("white-paint") box([0, 0, 1.0], [0.025, 0.52, 1.36]);
  material("dark-olive-paint") box([0.01, 0.012, 1.012], [0.032, 0.508, 1.24]);
  material("dark-blue-paint") box([0.01, 0.012, 1.245], [0.032, 0.508, 1.348]);
  material("white-paint") { box([0.02, 0.08, 1.285], [0.036, 0.43, 1.305]); box([0.02, 0.05, 1.12], [0.036, 0.25, 1.13]); box([0.02, 0.38, 1.1], [0.036, 0.42, 1.16]); }
}
// The small sign on the grass
translate([OUTSIDE[0] + 0.3, -1.78, 0]) {
  material("dark-timber") for (y = [0.04, 0.38]) box([-0.02, y, -0.3], [0.02, y + 0.03, 0.2]);
  translate([0.01, 0, 0]) { material("white-paint") box([0.005, 0, 0.1], [0.03, 0.45, 0.34]); material("dark-olive-paint") box([0.01, 0.012, 0.112], [0.036, 0.438, 0.328]);
    material("white-paint") { box([0.02, 0.06, 0.25], [0.04, 0.39, 0.29]); box([0.02, 0.05, 0.19], [0.04, 0.4, 0.21]); box([0.02, 0.2, 0.14], [0.04, 0.34, 0.155]); } }
}
