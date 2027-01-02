use <openheritage-1.scad>

// The keep has cottages round a small courtyard, and Castle Cottage leans on its northern wall. x is towards the sea.
// Measured on the 2024 laser survey. The openings towards the sea are from commons-73047599 and commons-124938207.
W = "granite-rubble";
T = "pale-granite";
R = "weathered-lead";  // corrugated iron
BRICK = "old-red-brick";
COURT = 2.75;  // the height of the courtyard

// A block whose foot slopes out, as all the old walls here do. It has to have no hollows.
module block(plan, top, out = 0.35) material(W) hull() {
  translate([0, 0, -1]) linear_extrude(1.5) offset(delta = out) polygon(plan);
  translate([0, 0, top - 0.5]) linear_extrude(0.5) polygon(plan);
}
function rect(a, b) = [a, [b[0], a[1]], b, [a[0], b[1]]];
// A roof that is one slope. `at` is its height at y = 0 or x = 0, and it rises by `up` a metre.
module slope(a, b, at, x = 0, y = 0) material(R) multmatrix([[1, 0, 0, 0], [0, 1, 0, 0], [x, y, 1, at], [0, 0, 0, 1]])
  translate([a[0], a[1], -0.15]) cube([b[0] - a[0], b[1] - a[1], 0.15]);
// Broken battlements along a wall: each is where it begins and ends, and its height.
module merlon(a, b, from, top) material(W) box([a[0], a[1], from - 0.1], [b[0], b[1], top]);
module court_window() casement_window(0.85, 1, lights = 2, panes = [2, 3], sides = BRICK, ring = BRICK, ring_width = 0.16, proud = 0.02, sill = "white-paint");
module court_door() opening("flat", 0.85, 2, fill = "grey-boards", sides = BRICK, depth = 0.12);
module slit(high = 1.05) casement_window(0.5, high, lights = 1, panes = [2, 3], sides = T);

openings() {
  union() {
    // The walls stand hollow, and the roofs lie inside them.
    difference() {
      union() {
        block(rect([-5, -0.6], [6, 5.6]), 9.3, 0.25);                   // north
        block(rect([-7.7, -10.2], [5.5, -4.2]), 9.3, 0.25);             // south
        block([[2.3, -10], [5.6, -10], [6.5, -7.6], [7.3, -4], [7.3, 2.3], [6, 5.4], [2.3, 5.4]], 9, 0.3);  // east
        block(rect([6, -4.9], [9.1, -0.7]), 9.75, 0.3);                 // the tall bay towards the sea
        block(rect([5.2, -0.8], [7.1, 2.3]), 9.15, 0.25);
        block(rect([4.5, -7.5], [6.7, -4.5]), 9.2, 0.25);
        block(rect([-7, -0.6], [-4.6, 3.3]), 9.35, 0.2);              // the thick north-western corner
        block(rect([-9.9, -5], [-7, 0.9]), 9, 0.2);                     // the entrance
      }
      material(W) {
        box([-4.3, 0.1, 6.5], [5.4, 5, 12]);
        box([-7, -9.6, 6.5], [4.9, -4.8, 12]);
        box([2.9, -9.3, 6.4], [5.2, 4.9, 12]);
        box([5.1, -4.3, 7.4], [8.5, -1.3, 12]);
        box([5.1, -1.3, 7.4], [6.5, 1.7, 12]);
        box([-9.2, -4.3, COURT], [2.35, -0.65, 12]);                    // the courtyard and the way in
      }
    }
    slope([-4.5, -0.1], [3.2, 5.2], 7.15, y = 0.36);
    slope([-7.2, -9.8], [3.2, -4.6], 5.45, y = -0.38);
    slope([2.8, -9.5], [5.5, 5.1], 6.1, x = 0.34);
    slope([5, -4.5], [8.7, -1.1], 6.1, x = 0.3);
    slope([5, -1.4], [6.7, 1.9], 6.1, x = 0.34);
  }
  // Towards the sea.
  translate([9.1, -2.7, 6.1]) rotate(90) slit(1.2);
  translate([6.95, -6.9, 5.6]) rotate(90) slit();
  translate([7.05, -6.9, 2.4]) rotate(90) slit(0.9);
  // Inside the courtyard. commons-21921105 shows a door between two windows. Which wall it is on is a guess.
  translate([-2, -0.6, COURT]) court_door();
  for (x = [-3.7, -0.3]) translate([x, -0.6, COURT + 0.9]) court_window();
  translate([-3, -4.2, COURT]) rotate(180) court_door();
  for (x = [-5, -1]) translate([x, -4.2, COURT + 0.9]) rotate(180) court_window();
  translate([2.3, -2.9, COURT]) rotate(-90) court_door();
  translate([2.3, -1.5, COURT + 0.9]) rotate(-90) court_window();
  // The way in from the land.
  translate([-9.95, -2, COURT + 0.3]) rotate(-90) opening("flat", 1.3, 2.5, sides = W, depth = 1.2);
}
material("worn-flags") box([-9.3, -4.35, COURT - 0.2], [2.4, -0.6, COURT]);

// What is left of the battlements.
for (y = [-9.9, -8.1, -6.3]) merlon([-7.7, y], [-7.15, y + 1], 9.3, 9.75);
for (x = [-6, -4.2, -1.8, 0.8, 2.8]) merlon([x, -10.2], [x + 1, -9.65], 9.3, 9.75);
for (x = [-3.6, -1.6, 0.6, 2.6]) merlon([x, 5.05], [x + 1, 5.6], 9.2, 9.6);
for (y = [0.2, 1.5]) merlon([6.55, y], [7.1, y + 0.65], 9.1, 9.5);
for (y = [-4.9, -3.1, -0.1]) merlon([-9.9, y], [-9.3, y + 0.9], 8.9, 9.3);

// Round turrets at three corners, and the chimneys.
module turret(x, y, r, from, top) translate([x, y, 0]) {
  material(W) translate([0, 0, from]) cylinder(r = r, h = top - from, $fn = 14);
  material("lichened-stone") translate([0, 0, top]) cylinder(r1 = r + 0.08, r2 = r - 0.2, h = 0.22, $fn = 14);
}
turret(-5.4, 4.7, 0.85, 3, 10.45);
turret(5, 4.65, 0.8, 5, 10.3);
turret(5, -9.6, 0.8, 7, 10.2);
turret(-6.9, -9.5, 0.75, 7, 10.1);
module stack(x, y, from, top) translate([x, y, from]) chimney_stack([0.95, 0.75], top - from, stone = "granite-courses", trim = T, cap = "slab", pots = 0);
stack(-3.1, 5.85, 6.5, 10);
stack(-3.5, -9, 8, 10.35);
stack(-0.1, -9.3, 8, 10.6);

// Castle Cottage, under one long slope of corrugated sheets.
CP = [[-6.1, 5.6], [6.1, 5.6], [6.1, 9], [0.3, 10.45], [-6.1, 10.45]];
module tilt() multmatrix([[1, 0, 0, 0], [0, 1, 0, 0], [0, -0.43, 1, 10.25], [0, 0, 0, 1]]) children();
openings() {
  material("granite-courses") intersection() {
    translate([0, 0, -1]) linear_extrude(12) polygon(CP);
    tilt() translate([-10, 0, -14]) cube([20, 14, 14]);
  }
  translate([6.1, 8.2, 2.75]) rotate(90) casement_window(1.5, 1.45, lights = 1, panes = [1, 1], transom = 1, frame = "timber", sides = T, sill = T);
  stand([6.1, 9], [0.3, 10.45]) {
    for (x = [1, 2.3]) translate([x, 0, 2.95]) casement_window(0.55, 1.1, lights = 1, panes = [1, 1], frame = "timber", sides = T, sill = T);
  }
  translate([-1.6, 10.45, 2.95]) rotate(180) opening("flat", 1.1, 2.1, fill = "dark-timber", sides = T, depth = 0.5);
}
tilt() material("weathered-lead") linear_extrude(0.1) offset(delta = 0.12) polygon(CP);
tilt() material("glass") for (p = [[-4, 7.2], [-3.2, 8.7], [-1.2, 7.4]]) translate([p[0], p[1], 0.1]) cube([0.6, 1, 0.03]);
material("aluminium") translate([4.2, 7, 7]) cylinder(d = 0.18, h = 1.1, $fn = 8);
