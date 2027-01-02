use <openheritage-1.scad>

// A ten-sided timber pavilion, plastered to look like stone. Its place, its width and the heights of its roof, battlements and
// pinnacles are from the laser survey of 2023. Everything else was measured on photographs of 2007 and 2025, with the survey as
// the ruler. x points out through the northern of the two entrance arches.
WALL = 3.27;             // from the middle to the outside of a wall
THICK = 0.28;
SIDE = 2 * WALL * tan(18);
CORNER = WALL / cos(18);
FLOOR = 0.2;
FOOT = -1.4;             // the ground falls 0.7 m from the entrance to the lake
SPRING = 3.05;           // where the arches begin to curve
ROOF = 6.33;             // laser
SILL = 6.72;             // the gaps in the battlements
TOP = 7.02;              // laser
SHAFT = 7.3;             // the square tops of the piers
TIP = 8.45;              // laser points reach 8.02, and thin points are measured low
WHITE = "white-render";
CAP = "portland-stone";
PALE = "cladding";

// Two arches are the way in and four look over the lake. The four between them are boarded up to the height of a door.
OPEN = [0, -36, 108, 144, 180, 216];
BOARDED = [36, 72, -72, -108];

// Draws against the outside of one wall: x along it, y up, and z outwards.
module face(a) rotate(a) translate([WALL, 0, 0]) rotate([90, 0, 90]) children();
// The ogee outline of an arch, from its foot, `out` larger all round.
CURVE = [[0.74, SPRING], [0.73, 3.25], [0.68, 3.48], [0.58, 3.74], [0.43, 3.98], [0.29, 4.15], [0.17, 4.31], [0.08, 4.48], [0.03, 4.6], [0, 4.7]];
module ogee(out = 0, foot = FLOOR) {
  right = [for (p = CURVE) [p[0] == 0 ? 0 : p[0] + out, p[1] + out * (p[0] < 0.5 ? 1 : 0.4)]];
  polygon(concat([[-0.74 - out, foot], [0.74 + out, foot]], right, [for (i = [len(right) - 2 : -1 : 0]) [-right[i][0], right[i][1]]]));
}
module quatrefoil(r) { for (a = [0 : 90 : 270]) rotate(a) translate([r * 0.52, 0]) circle(r = r * 0.48, $fn = 11); circle(r = r * 0.55, $fn = 8); }
// A curved bar, as a row of points with its width.
module ribbon(points, width) for (i = [0 : len(points) - 2]) hull() for (p = [points[i], points[i + 1]]) translate(p) circle(d = width, $fn = 6);
// Two curves cross the head of every arch and meet in a point that hangs down.
HANGING = [[0.44, 3.95], [0.3, 3.84], [0.17, 3.66], [0.08, 3.42], [0.035, 3.2], [0, 3]];

module wall(a) {
  material(WHITE) {
    face(a) translate([0, 0, -THICK]) linear_extrude(THICK) difference() {
      translate([-SIDE / 2, FOOT]) square([SIDE, ROOF - FOOT]);
      ogee();
      translate([0, 5.37]) quatrefoil(0.33);
    }
    // The raised edge of the arch, and the ring round the quatrefoil.
    face(a) linear_extrude(0.035) difference() { ogee(0.07); ogee(0); translate([-2, -1]) square([4, 1.2]); }
    face(a) translate([0, 5.37]) linear_extrude(0.05) difference() { circle(r = 0.43, $fn = 22); circle(r = 0.36, $fn = 22); }
    // The bars stand in the middle of the wall's thickness.
    face(a) translate([0, 0, -0.17]) linear_extrude(0.1) { ribbon(HANGING, 0.085); mirror([1, 0]) ribbon(HANGING, 0.085); }
    // A row of small arches in relief under the string course.
    face(a) for (i = [-4 : 4]) translate([i * 0.2, 6.03]) linear_extrude(0.03) { polygon([[-0.1, 0.2], [-0.1, 0.12], [-0.03, 0.05], [0, -0.03], [0.03, 0.05], [0.1, 0.12], [0.1, 0.2], [0.06, 0.2], [0, 0.1], [-0.06, 0.2]]); }
    face(a) translate([-SIDE / 2, 6.2]) { linear_extrude(0.05) square([SIDE, 0.16]); linear_extrude(0.09) translate([0, 0.05]) square([SIDE, 0.07]); }
    // The battlements: a wide tooth in the middle and half ones beside the piers.
    face(a) translate([0, 0, -0.2]) linear_extrude(0.2) { translate([-SIDE / 2, 6.3]) square([SIDE, SILL - 6.3]); translate([-0.24, 6.6]) square([0.48, TOP - 6.65]); for (s = [-1, 1]) translate([s * 0.79 - 0.23, 6.6]) square([0.46, TOP - 6.65]); }
  }
  material(CAP) {
    face(a) translate([0, 0, -0.24]) linear_extrude(0.28) { translate([-0.27, TOP - 0.06]) square([0.54, 0.06]); for (s = [-1, 1]) translate([s * 0.79 - 0.25, TOP - 0.06]) square([0.5, 0.06]); for (s = [-1, 1]) translate([s * 0.4 - 0.17, SILL - 0.02]) square([0.34, 0.05]); }
    // The stone sill of the arch, and a step up to it on the side of the entrance.
    face(a) translate([-0.85, FLOOR - 0.06, -0.35]) cube([1.7, 0.08, 0.39]);
    if (abs(a) < 80) face(a) translate([-0.85, -0.5, -0.1]) cube([1.7, 0.6, 0.28]);
  }
}

// The boards stop at a rail, then sweep up into a point that nearly meets the one hanging down.
module boards(a) {
  material(PALE) face(a) translate([0, 0, -0.2]) linear_extrude(0.06) polygon(concat([[-0.76, FLOOR], [0.76, FLOOR], [0.76, 2.17], [0.6, 2.02], [0.42, 2.0], [0.25, 2.12], [0.12, 2.38], [0.04, 2.7], [0, 2.98], [-0.04, 2.7], [-0.12, 2.38], [-0.25, 2.12], [-0.42, 2.0], [-0.6, 2.02], [-0.76, 2.17]]));
  material(PALE) for (side = [0, 1]) face(a) translate([0, 0, side ? -0.235 : -0.14]) linear_extrude(0.035) { for (y = [FLOOR, 1.75]) translate([-0.76, y]) square([1.52, 0.2]); for (i = [-3 : 3]) translate([i * 0.2 - 0.012, 0.3]) square([0.024, 1.5]); }
}

// A pier stands at each corner, and is deeper below the sloping stone where the arches spring.
module pier(a) rotate(a) {
  material(WHITE) {
    box([CORNER - 0.3, -0.2, FOOT], [CORNER + 0.17, 0.2, SHAFT]);
    box([CORNER - 0.1, -0.2, FOOT], [CORNER + 0.33, 0.2, SPRING - 0.1]);
    box([CORNER - 0.3, -0.27, FOOT], [CORNER + 0.42, 0.27, 0.22]);
    // Little pointed heads of the sunk panels on the front.
    for (z = [SPRING - 0.33, SHAFT - 0.17], x = [CORNER + (z < 4 ? 0.33 : 0.17)]) for (s = [-1, 1]) hull() { box([x, s * 0.1 - 0.012, z - 0.06], [x + 0.02, s * 0.1 + 0.012, z - 0.03]); box([x, -0.012, z + 0.05], [x + 0.02, 0.012, z + 0.08]); }
    // The spirelet, with its rows of leaves.
    translate([CORNER - 0.04, 0, SHAFT + 0.05]) rotate(45) cylinder(r1 = 0.24, r2 = 0.06, h = TIP - SHAFT - 0.1, $fn = 4);
    for (k = [0 : 7]) let (w = 0.19 - 0.0165 * k) translate([CORNER - 0.04, 0, SHAFT + 0.12 + k * 0.125]) rotate(45) cylinder(r1 = w * 1.18 + 0.05, r2 = w * 1.18 + 0.01, h = 0.045, $fn = 4);
    translate([CORNER - 0.04, 0, TIP - 0.12]) rotate(45) cylinder(r1 = 0.07, r2 = 0.11, h = 0.12, $fn = 4);
  }
  material(CAP) {
    hull() { box([CORNER, -0.23, SPRING - 0.12], [CORNER + 0.37, 0.23, SPRING - 0.06]); box([CORNER, -0.21, SPRING + 0.02], [CORNER + 0.18, 0.21, SPRING + 0.08]); }
    translate([CORNER - 0.04, 0, SHAFT]) box([-0.25, -0.24, -0.03], [0.25, 0.24, 0.06]);
  }
  // Inside, an eight-sided shaft with rings climbs to the vault.
  material(WHITE) translate([CORNER - 0.4, 0, 0]) turned([[0.2, 0], [0.2, 0.28], [0.15, 0.4], [0.13, 0.45], [0.13, 1.5], [0.155, 1.53], [0.13, 1.56], [0.13, 2.78], [0.155, 2.81], [0.13, 2.84], [0.13, FANS - 0.25], [0.16, FANS - 0.2], [0.15, FANS - 0.12], [0.2, FANS - 0.04], [0.2, FANS]], 8);
}

// The ceiling, from a photograph taken straight up: a fan spreads from each corner to a flat star in the middle. Each layer of
// paint hangs a little below the last.
INSIDE = WALL - THICK + 0.06;
FANS = 4.35;             // where the fans begin, above the heads of the shafts
FLAT = 6.05;
SPREAD = 1.04;           // how far a fan reaches
CREAM = "golden-limewash";
PINK = "clay-pot";
function trumpet(r) = let (t = 1 - (r - 0.15) / (SPREAD - 0.15)) FANS + (FLAT - FANS) * sqrt(1 - t * t);
module fan(from, to, angle, steps, out = 0) rotate(180 - angle / 2) rotate_extrude(angle = angle, $fn = steps) {
  r = [for (i = [0 : 3]) from + (to - from) * i / 3];
  polygon(concat([for (x = r) [x, trumpet(x) - out - (x < 0.3 ? out : 0)]], [[to, FLAT + 0.1], [from, FLAT + 0.1]]));
}
module paint(layer) translate([0, 0, FLAT - 0.015 * layer]) linear_extrude(0.05) children();
function around(r, a) = r * [cos(a), sin(a)];
module line(a, b, width = 0.045) hull() { translate(a) circle(d = width, $fn = 4); translate(b) circle(d = width, $fn = 4); }
module ceiling() {
  material(CREAM) translate([0, 0, FLAT]) rotate(18) cylinder(r = INSIDE / cos(18), h = ROOF - FLAT, $fn = 10);
  for (a = [18 : 36 : 342]) rotate(a) {
    translate([INSIDE / cos(18), 0, 0]) {
      material(CREAM) fan(0.15, 0.7, 150, 20);
      material(PINK) fan(0.7, SPREAD, 150, 20);
      for (t = [-24, 24]) material(CREAM) rotate(t) for (q = [[0.73, 9, 0.11], [0.73, -9, 0.11], [0.84, 0, 0.11]]) rotate(q[1]) translate([-q[0], 0, trumpet(q[0]) - 0.03]) cylinder(r = q[2], h = 0.07, $fn = 6);
      material(WHITE) for (t = [-48, 0, 48]) rotate(t) fan(0.15, SPREAD, 3, 120, 0.02);
    }
    // The petals of the star, one on each side of every rib, and the small ones inside the ring.
    rotate(18) {
      for (m = [0, 1]) mirror([0, m]) {
        material(WHITE) paint(3) { line(around(1.5, 18), around(1.72, 13)); line(around(1.72, 13), around(1.92, 7)); line(around(1.92, 7), around(2.14, 0)); }
        material(WHITE) paint(3) line(around(2.18, 18), around(2.61, 0));
      }
      material(PINK) paint(1) polygon([[0, 0], around(1.5, 18), around(1.72, 13), around(1.92, 7), around(2.14, 0), around(1.92, -7), around(1.72, -13), around(1.5, -18)]);
      material(CREAM) paint(2) polygon([around(0.68, 18), around(1.3, 18), around(1.42, 14), around(1.5, 9), around(1.56, 5), around(1.84, 0), around(1.56, -5), around(1.5, -9), around(1.42, -14), around(1.3, -18), around(0.68, -18)]);
      material(CREAM) paint(2) polygon([around(0.1, 18), around(0.42, 11), around(0.5, 7), around(0.58, 0), around(0.5, -7), around(0.42, -11), around(0.1, -18)]);
    }
    material(WHITE) paint(3) line([0.05, 0], [2.18, 0]);
  }
  material(WHITE) { paint(3) difference() { circle(r = 0.69, $fn = 20); circle(r = 0.64, $fn = 20); } translate([0, 0, FLAT - 0.06]) cylinder(r1 = 0.06, r2 = 0.11, h = 0.1, $fn = 12); }
}

for (a = concat(OPEN, BOARDED)) { wall(a); pier(a + 18); }
for (a = BOARDED) boards(a);
ceiling();
material("lead") translate([0, 0, ROOF - 0.02]) rotate(18) cylinder(r = CORNER - 0.2, h = 0.05, $fn = 10);
// The floor is brown stone, with a pale band from each corner, a star of pale triangles whose points nearly touch, and a ring.
material("brown-sandstone") translate([0, 0, FOOT]) rotate(18) cylinder(r = CORNER - 0.15, h = FLOOR - FOOT, $fn = 10);
material("portland-stone") translate([0, 0, FLOOR - 0.01]) linear_extrude(0.03) {
  for (a = [18 : 36 : 342]) rotate(a) { translate([1.95, -0.19]) square([1.25, 0.38]); polygon([around(2.02, -17), around(2.04, 0), around(2.02, 17), around(1.62, 2), around(1.62, -2)]); }
  difference() { circle(r = 0.95, $fn = 30); circle(r = 0.68, $fn = 30); }
}

// A painted seat against the boards on the far side of the entrance.
material(WHITE) rotate(72) translate([INSIDE - 0.62, 0, FLOOR]) {
  for (i = [0 : 3]) box([-0.02 + i * 0.115, -0.6, 0.41], [0.08 + i * 0.115, 0.6, 0.45]);
  for (y = [-0.58, 0.53], x = [0, 0.4]) box([x, y, 0], [x + 0.05, y + 0.05, x > 0 ? 0.9 : 0.66]);
  for (y = [-0.59, 0.53]) box([-0.03, y, 0.63], [0.45, y + 0.06, 0.67]);
  for (z = [0.52, 0.84]) box([0.41, -0.58, z], [0.44, 0.58, z + 0.07]);
  for (i = [-5 : 5]) box([0.415, i * 0.1 - 0.025, 0.5], [0.435, i * 0.1 + 0.025, 0.86]);
}
// The board that tells its story, to the left as you walk up.
translate([-0.2, -5.4, -0.25]) rotate(-36) {
  material("black-iron") for (y = [-0.5, 0.45]) box([-0.05, y, -0.6], [0, y + 0.05, 1]);
  translate([0, 0, 0.95]) rotate([0, 40, 0]) { material("dark-blue-paint") box([-0.45, -0.57, 0], [0.25, 0.57, 0.04]); material("white-paint") { box([-0.12, -0.48, 0.03], [0.18, -0.1, 0.05]); box([-0.12, 0, 0.03], [0.18, 0.48, 0.05]); } }
}
