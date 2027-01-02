// The Temple of Bellona: a white room with a round drum and a flat-topped dome, behind a porch of four columns in two pairs.
// Lengths are in metres. Zero is the middle of the dome, on the grass at 8.3 m above sea level, and the porch faces minus y.
// "Laser" is a height or a place measured in the laser points. "Photo" was scaled from a photograph, against those heights.

use <openheritage-1.scad>

WHITE = "white-render";
LEAD = "weathered-lead";

EAVES = 4.37;            // laser, 12.67 m above sea level
RIDGE = 5.41;            // laser, 13.71
ROOF_HALF = 2.58;        // laser, from the ridge to the edge
ROOF_FRONT = -4.35;      // laser
ROOF_BACK = 2.35;        // the far edge is under trees: from the back of the drum, and the length on OpenStreetMap
HALF = 2.22;             // half the width of the walls, photo
FRONT = -4.05;           // front of the beam, photo
CELL = -2.2;             // front wall of the room, photo
BACK = 2.05;

FLOOR = 0.12;
COLUMN_TOP = 3.45;       // photo
BEAM = 3.72;             // top of the plain beam, under the frieze
FRIEZE = 4.14;           // top of the frieze
COLUMNS = [-1.99, -0.97, 0.97, 1.99];  // photo: two pairs, and a wide way in
COLUMN = 0.215;          // radius at the foot, photo
COLUMN_LINE = -3.8;

DRUM = 1.8;             // photo and laser
DRUM_TOP = 5.8;          // laser, 14.1
DOME = 1.48;             // photo
DOME_TOP = 6.76;         // laser, 15.05
CAP = 0.98;              // the flat top, photo

SLOPE = (RIDGE - EAVES) / ROOF_HALF;

// A flat drawing of [x, z], from one y to another
module along_y(from, to) translate([0, to, 0]) rotate([90, 0, 0]) linear_extrude(to - from) children();
// A band under the slopes of the roof, between two depths below its top
module under_slopes(top, bottom, half) polygon([[-half, RIDGE - SLOPE * half - top], [0, RIDGE - top], [half, RIDGE - SLOPE * half - top],
  [half, RIDGE - SLOPE * half - bottom], [0, RIDGE - bottom], [-half, RIDGE - SLOPE * half - bottom]]);

// The three upright bars of the frieze, on 0
module bars(wide, high) for (i = [-1 : 1]) box([i * wide * 0.35 - wide * 0.12, -0.035, 0], [i * wide * 0.35 + wide * 0.12, 0.02, high]);
// The small block under the cornice, and the thin strip of pegs under the frieze, that go with each set of bars
module block(wide) {
  box([-wide / 2, -0.23, FRIEZE + 0.005], [wide / 2, 0.02, FRIEZE + 0.07]);
  box([-wide / 2, -0.045, BEAM - 0.075], [wide / 2, 0.02, BEAM - 0.04]);
}
// The carved panels: an ox skull with garlands, or a dish, by turns
module skull() {
  translate([0, 0, 0.19]) rotate([90, 0, 0]) cylinder(r1 = 0.1, r2 = 0.05, h = 0.05, $fn = 7);
  box([-0.045, -0.045, 0.05], [0.045, 0.02, 0.2]);
  for (side = [-1, 1]) bar([side * 0.05, -0.02, 0.27], [side * 0.14, -0.02, 0.36], 0.035);
}
module dish() translate([0, 0, 0.21]) rotate([90, 0, 0]) difference() {
  cylinder(r1 = 0.15, r2 = 0.12, h = 0.045, $fn = 10);
  translate([0, 0, 0.025]) cylinder(r1 = 0.04, r2 = 0.1, h = 0.05, $fn = 10);
}

// The room
material(WHITE) difference() {
  box([-HALF, CELL, -0.5], [HALF, BACK, FRIEZE + 0.1]);
  translate([0, CELL, 0]) box([-0.5, -0.1, FLOOR], [0.5, 0.2, 2.28]);
}
material("weathered-stone") box([-HALF - 0.05, CELL - 0.02, -0.5], [HALF + 0.05, BACK + 0.05, 0.14]);
// A plain moulding under the eaves of the room
cornice([[-HALF, CELL - 0.05], [-HALF, BACK], [HALF, BACK], [HALF, CELL - 0.05]], EAVES - 0.03, 0.26, 0.24, stone = WHITE);

// The door, its frame and the shelf over it
translate([0, CELL, 0]) {
  material("weathered-stone") box([-0.72, -0.28, 0], [0.72, 0.15, FLOOR + 0.1]);
  material("dark-timber") {
    box([-0.5, 0.1, FLOOR], [0.5, 0.16, 2.28]);
    for (side = [-1, 1], z = [[0.35, 0.9], [1.05, 1.78], [1.9, 2.18]])
      box([side * 0.25 - 0.16, 0.07, z[0]], [side * 0.25 + 0.16, 0.11, z[1]]);
  }
  material(WHITE) {
    for (side = [-1, 1]) box([side * 0.59 - 0.1, -0.06, FLOOR], [side * 0.59 + 0.1, 0.05, 2.3]);
    box([-0.69, -0.06, 2.28], [0.69, 0.05, 2.48]);
    box([-0.66, -0.04, 2.47], [0.66, 0.05, 2.64]);
    box([-0.74, -0.12, 2.63], [0.74, 0.05, 2.7]);
    box([-0.82, -0.2, 2.69], [0.82, 0.05, 2.78]);
  }
}
// Flat columns on the wall behind the round ones
for (x = COLUMNS) translate([x, CELL, 0]) pilaster(0.36, COLUMN_TOP, stone = WHITE, out = 0.1);

// The porch
material("paving") box([-HALF - 0.1, FRONT - 0.15, -0.5], [HALF + 0.1, CELL, FLOOR]);
for (x = COLUMNS) translate([x, COLUMN_LINE, FLOOR - 0.01]) column(COLUMN_TOP - FLOOR + 0.02, COLUMN, stone = WHITE, sides = 18);
material(WHITE) difference() {
  box([-HALF, FRONT, COLUMN_TOP], [HALF, CELL + 0.1, EAVES - 0.1]);
  box([-HALF + 0.46, FRONT + 0.46, COLUMN_TOP - 0.1], [HALF - 0.46, CELL, COLUMN_TOP + 0.3]);
}
// The thin band between the beam and the frieze
cornice([[-HALF, CELL], [-HALF, FRONT], [HALF, FRONT], [HALF, CELL]], BEAM, 0.05, 0.04, stone = WHITE, kind = "plain");
material(WHITE) {
  // nine sets of bars and eight carved panels across the front, and four sets along each side
  for (i = [0 : 8]) translate([-2.085 + i * 0.5213, FRONT, 0]) {
    translate([0, 0, BEAM]) bars(0.25, FRIEZE - BEAM);
    block(0.25);
  }
  for (i = [0 : 7]) translate([-2.085 + (i + 0.5) * 0.5213, FRONT, BEAM]) if (i % 2 == 0) dish(); else skull();
  for (side = [[[-HALF, CELL], [-HALF, FRONT]], [[HALF, FRONT], [HALF, CELL]]], i = [0 : 2])
    stand(side[0], side[1]) translate([side[0][0] < 0 ? 1.7 - i * 0.56 : 0.15 + i * 0.56, 0, 0]) {
      translate([0, 0, BEAM]) bars(0.25, FRIEZE - BEAM);
      block(0.25);
    }
}
cornice([[-HALF, CELL + 0.1], [-HALF, FRONT], [HALF, FRONT], [HALF, CELL + 0.1]], EAVES - 0.03, 0.28, 0.13, stone = WHITE);

// The gables: a plain wall set back under the edge of the roof, with blocks up each slope
material(WHITE) {
  along_y(FRONT + 0.02, FRONT + 0.3) polygon([[-HALF, EAVES - 0.1], [HALF, EAVES - 0.1], [0, RIDGE - 0.1]]);
  along_y(BACK - 0.3, BACK) polygon([[-HALF, EAVES - 0.1], [HALF, EAVES - 0.1], [0, RIDGE - 0.1]]);
  for (y = [[ROOF_FRONT + 0.02, FRONT + 0.1], [BACK - 0.1, ROOF_BACK - 0.02]]) along_y(y[0], y[1]) under_slopes(0.05, 0.17, ROOF_HALF - 0.02);
  along_y(FRONT - 0.04, FRONT + 0.1) under_slopes(0.15, 0.27, HALF - 0.1);
  for (side = [-1, 1], x = [0, 0.52, 1.04, 1.56, 2.08]) translate([0, ROOF_FRONT + 0.08, 0]) along_y(0, 0.25)
    polygon([for (p = [[x - 0.12, 0.16], [x + 0.12, 0.16], [x + 0.12, 0.23], [x - 0.12, 0.23]]) [side * p[0], RIDGE - SLOPE * p[0] - p[1]]]);
}

// The roof, in sheets of lead with a rolled edge between them
material(LEAD) {
  along_y(ROOF_FRONT, ROOF_BACK) under_slopes(0, 0.07, ROOF_HALF);
  for (side = [-1, 1], y = [-3.75 : 0.6 : 2.2]) bar([0, y, RIDGE - 0.01], [side * ROOF_HALF, y, EAVES - 0.01], 0.05);
}

// The drum
material(WHITE) turned([[DRUM, EAVES - 0.2], [DRUM, DRUM_TOP - 0.24], [DRUM + 0.04, DRUM_TOP - 0.23], [DRUM + 0.05, DRUM_TOP - 0.15],
  [DRUM + 0.13, DRUM_TOP - 0.1], [DRUM + 0.17, DRUM_TOP - 0.07], [DRUM + 0.17, DRUM_TOP]], 40);
// The dome: an upright band, then a curve up to the flat top
function curve(t) = [CAP - 0.06 + (DOME - CAP + 0.06) * cos(t), DRUM_TOP + 0.22 + (DOME_TOP - DRUM_TOP - 0.34) * sin(t)];
material("lead") {
  turned(concat([[DRUM + 0.16, DRUM_TOP - 0.01], [DRUM + 0.15, DRUM_TOP + 0.02], [DOME + 0.06, DRUM_TOP + 0.05], [DOME + 0.04, DRUM_TOP + 0.22]],
    [for (i = [0 : 5]) curve(i * 18)], [[CAP - 0.06, DOME_TOP - 0.08], [CAP, DOME_TOP - 0.08], [CAP, DOME_TOP], [CAP - 0.1, DOME_TOP + 0.02]]), 28);
  for (a = [0 : 27]) rotate(a * 360 / 28) for (i = [0 : 2])
    let (p = curve(i * 30), q = curve(i * 30 + 30)) bar([p[0], 0, p[1]], [q[0], 0, q[1]], 0.035);
}
