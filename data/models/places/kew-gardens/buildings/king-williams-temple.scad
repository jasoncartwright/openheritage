// King William's Temple: a stone room with a porch of four columns at each end. Lengths are in metres, and zero is the middle
// of its roof, at ground level, 9.2 m above sea level. Minus y is its west end, where steps go down to the Mediterranean Garden.
// "Laser" is measured in the laser points. "Photo" was scaled from a photograph, against those.

use <openheritage-1.scad>

STONE = "ashlar";
PLAIN = "carved-stone";
LEAD = "lead";

RIDGE = 5.92;            // laser, 15.12 m above sea level
ROOF_HALF = 3.1;         // laser, from the ridge to the eaves
ROOF_END = 5.97;         // laser, from the middle to each end
SLOPE = 0.364;           // laser
EAVES = RIDGE - SLOPE * ROOF_HALF;
FLOOR = 0.44;            // laser
COLUMN_TOP = 3.8;        // photo
BEAM = 4.1;              // top of the plain beam
FRIEZE = 4.56;           // top of the frieze
HALF = 2.7;              // half the width of the walls, photo
END = 5.6;               // from the middle to the front of each porch
ROOM = 3.75;             // and to the end walls of the room, photo
COLUMNS = [-2.47, -1, 1, 2.47];  // photo
COLUMN = 0.215;
COLUMN_LINE = 5.35;
PITCH = 2 * 2.57 / 10;   // from one set of bars in the frieze to the next, photo
ALONG = 2 * 5.47 / 21;

module along_y(from, to) translate([0, to, 0]) rotate([90, 0, 0]) linear_extrude(to - from) children();
module under_slopes(top, bottom, half) polygon([[-half, RIDGE - SLOPE * half - top], [0, RIDGE - top], [half, RIDGE - SLOPE * half - top],
  [half, RIDGE - SLOPE * half - bottom], [0, RIDGE - bottom], [-half, RIDGE - SLOPE * half - bottom]]);
module both_ends() for (turn = [0, 180]) rotate(turn) children();
module both_sides() for (side = [[[-HALF, END], [-HALF, -END]], [[HALF, -END], [HALF, END]]]) stand(side[0], side[1]) children();

// The bars of the frieze, with the strip of pegs under them and the block over them
module bars(wide = 0.22) {
  for (i = [-1 : 1]) box([i * wide * 0.35 - wide * 0.12, -0.03, BEAM], [i * wide * 0.35 + wide * 0.12, 0.02, FRIEZE]);
  box([-wide / 2, -0.04, BEAM - 0.08], [wide / 2, 0.02, BEAM - 0.05]);
  box([-wide / 2, -0.24, FRIEZE + 0.01], [wide / 2, 0.02, FRIEZE + 0.08]);
}

// The room, with a row of small windows high in each side, between the bars of the frieze. The porches are hollow above
material(STONE) difference() {
  union() {
    box([-HALF, -ROOM, -0.5], [HALF, ROOM, FRIEZE + 0.05]);
    box([-HALF, -END, COLUMN_TOP], [HALF, END, FRIEZE + 0.15]);
  }
  both_ends() box([-HALF + 0.45, -END + 0.45, COLUMN_TOP - 0.1], [HALF - 0.45, -ROOM, COLUMN_TOP + 0.25]);
  both_sides() for (i = [4 : 16]) translate([END - 5.47 + (i + 0.5) * ALONG, 0, 0]) box([-0.145, -0.1, BEAM + 0.05], [0.145, 0.2, BEAM + 0.37]);
  // the doorway and two windows on the west, and a blind doorway on the east
  translate([0, -ROOM, 0]) {
    box([-0.53, -0.1, FLOOR], [0.53, 0.2, FLOOR + 2.3]);
    for (x = [-1.73, 1.73]) box([x - 0.37, -0.1, FLOOR + 0.87], [x + 0.37, 0.15, FLOOR + 2.62]);
  }
  rotate(180) translate([0, -ROOM, 0]) box([-0.53, -0.1, FLOOR], [0.53, 0.12, FLOOR + 2.3]);
}
material("window-glass") both_sides() for (i = [4 : 16]) translate([END - 5.47 + (i + 0.5) * ALONG, 0, 0])
  box([-0.15, 0.15, BEAM + 0.04], [0.15, 0.21, BEAM + 0.38]);
both_sides() material(STONE) {
  for (i = [0 : 21]) translate([END - 5.47 + i * ALONG, 0, 0]) bars();
  box([0, -0.04, BEAM - 0.05], [2 * END, 0.02, BEAM]);
}
both_ends() translate([0, -END, 0]) material(STONE) {
  for (i = [-5 : 5]) translate([i * PITCH, 0, 0]) bars();
  box([-HALF - 0.04, -0.04, BEAM - 0.05], [HALF + 0.04, 0.02, BEAM]);
}
// Flat columns at the corners of the room
both_sides() for (at = [END - ROOM + 0.17, END + ROOM - 0.17]) translate([at, 0, 0]) pilaster(0.36, COLUMN_TOP, stone = STONE, out = 0.06);

// Inside each porch
both_ends() translate([0, -ROOM, 0]) {
  material(STONE) {
    for (side = [-1, 1]) {
      box([side * 0.66 - 0.13, -0.07, FLOOR], [side * 0.66 + 0.13, 0.05, FLOOR + 2.34]);
      box([side * 2.5 - 0.2, -0.08, FLOOR], [side * 2.5 + 0.2, 0.05, COLUMN_TOP]);
    }
    box([-0.79, -0.07, FLOOR + 2.3], [0.79, 0.05, FLOOR + 2.52]);
    box([-0.76, -0.05, FLOOR + 2.5], [0.76, 0.05, FLOOR + 2.68]);
    box([-0.88, -0.17, FLOOR + 2.67], [0.88, 0.05, FLOOR + 2.77]);
  }
}
// The west door has glass in its upper panels
translate([0, -ROOM + 0.12, FLOOR]) {
  material("timber") {
    box([-0.53, 0.02, 0], [0.53, 0.09, 2.3]);
    for (x = [-0.47, 0, 0.47]) box([x - 0.06, -0.02, 0], [x + 0.06, 0.05, 2.3]);
    for (z = [0.1, 0.78, 1.78, 2.24]) box([-0.53, -0.015, z - 0.08], [0.53, 0.05, z + 0.06]);
  }
  material("window-glass") for (x = [-0.235, 0.235], z = [[0.84, 1.7], [1.84, 2.16]]) box([x - 0.18, 0.005, z[0]], [x + 0.18, 0.05, z[1]]);
}
for (x = [-1.73, 1.73]) translate([x, -ROOM, FLOOR + 0.87]) {
  // a wide pane in the middle and narrow ones round it
  material("window-glass") box([-0.37, 0.11, 0], [0.37, 0.16, 1.75]);
  material("white-paint") {
    for (i = [-0.35, -0.2, 0.2, 0.35]) box([i - 0.018, 0.07, 0], [i + 0.018, 0.13, 1.75]);
    for (z = [0.02, 0.17, 0.62, 1.13, 1.58, 1.73]) box([-0.37, 0.075, z - 0.018], [0.37, 0.13, z + 0.018]);
  }
  material(STONE) {
    box([-0.47, -0.1, -0.1], [0.47, 0.05, 0]);
    for (side = [-1, 1]) box([side * 0.42 - 0.05, -0.04, 0], [side * 0.42 + 0.05, 0.05, 1.83]);
    box([-0.47, -0.04, 1.75], [0.47, 0.05, 1.85]);
  }
}
// The east doorway is blind, with three panels of stone
rotate(180) translate([0, -ROOM + 0.1, FLOOR]) material(STONE) for (z = [[0.15, 0.9], [1.02, 1.55], [1.67, 2.18]])
  box([-0.4, -0.02, z[0]], [0.4, 0.05, z[1]]);

// The porches: a stone floor with steps, and the columns
both_ends() {
  material("paving") box([-HALF - 0.1, -5.75, -0.5], [HALF + 0.1, -ROOM + 0.05, FLOOR]);
  for (x = COLUMNS) translate([x, -COLUMN_LINE, FLOOR - 0.01]) column(COLUMN_TOP - FLOOR + 0.02, COLUMN, stone = PLAIN, sides = 18);
}
material("weathered-concrete") {
  for (step = [[6.1, 0.3], [6.45, 0.15]]) box([-HALF + 0.3, -step[0], -0.5], [HALF - 0.3, -5.7, step[1]]);
  for (step = [[6.15, 0.3], [6.6, 0.15]]) box([-HALF, 5.7, -0.5], [HALF, step[0], step[1]]);
}

// The cornice, the gables and the roof
cornice([[-HALF, END], [-HALF, -END], [HALF, -END], [HALF, END]], EAVES - 0.03, 0.3, 0.15, stone = STONE, closed = true);
both_ends() material(STONE) {
  along_y(-END, -END + 0.3) polygon([[-HALF, FRIEZE], [HALF, FRIEZE], [HALF, EAVES - 0.05], [0, RIDGE - 0.1], [-HALF, EAVES - 0.05]]);
  along_y(-ROOF_END + 0.03, -END + 0.1) under_slopes(0.05, 0.17, ROOF_HALF - 0.03);
  along_y(-END - 0.05, -END + 0.1) under_slopes(0.15, 0.3, HALF - 0.15);
  for (side = [-1, 1], x = [0 : PITCH : 2.3]) translate([0, -ROOF_END + 0.1, 0]) along_y(0, 0.28)
    polygon([for (p = [[x - 0.11, 0.16], [x + 0.11, 0.16], [x + 0.11, 0.23], [x - 0.11, 0.23]]) [side * p[0], RIDGE - SLOPE * p[0] - p[1]]]);
}
material(LEAD) {
  along_y(-ROOF_END, ROOF_END) under_slopes(0, 0.06, ROOF_HALF);
  for (side = [-1, 1], i = [0 : 13]) bar([0, (i - 6.5) * 0.86, RIDGE], [side * (ROOF_HALF + 0.02), (i - 6.5) * 0.86, EAVES], 0.09);
  bar([0, -ROOF_END, RIDGE], [0, ROOF_END, RIDGE], 0.09);
  for (side = [-1, 1]) box([side * ROOF_HALF - 0.05, -ROOF_END + 0.05, EAVES - 0.09], [side * ROOF_HALF + 0.05, ROOF_END - 0.05, EAVES - 0.01]);
}
// A rainwater pipe on the north side, beside the eastern porch
material("rail") {
  bar([-HALF - 0.1, ROOM - 0.45, 0], [-HALF - 0.1, ROOM - 0.45, 4.2], 0.09);
  box([-HALF - 0.17, ROOM - 0.52, 4.15], [-HALF, ROOM - 0.38, 4.3]);
  bar([-HALF - 0.1, ROOM - 0.45, 4.28], [-ROOF_HALF, ROOM - 0.45, EAVES - 0.05], 0.06);
}

// The steps down to the garden, in two flights through a rough stone wall. Their heights are from the laser. They stand 1.3 m further
// out than it has them, because the ground of the map is smoother than the real one and would bury them
FLIGHT = [-16.6, -19.9, -0.38, -1.72];  // the top and the foot along y, and their heights
WIDE = 1.3;
COUNT = 9;
DEEP = (FLIGHT[0] - FLIGHT[1]) / COUNT;
HIGH = (FLIGHT[2] - FLIGHT[3]) / COUNT;
for (i = [0 : COUNT - 1]) {
  material("dark-rubble") box([-WIDE - 0.02, FLIGHT[0] - (i + 1) * DEEP + 0.05, FLIGHT[3] - 0.6], [WIDE + 0.02, FLIGHT[0] + 0.3 - i * DEEP, FLIGHT[2] - i * HIGH]);
  material("weathered-concrete") box([-WIDE - 0.02, FLIGHT[0] - (i + 1) * DEEP, FLIGHT[2] - i * HIGH - 0.01], [WIDE + 0.02, FLIGHT[0] + 0.3 - i * DEEP, FLIGHT[2] + 0.06 - i * HIGH]);
}
material("weathered-concrete") {
  box([-1.15, FLIGHT[0], -1.2], [1.15, -11.9, -0.3]);
  for (i = [0 : 2]) box([-1.15, -11.3 - i * 0.35, -1], [1.15, -10.6 - i * 0.35, 0.03 - i * 0.145]);
}
material("old-rubble") for (side = [-1, 1]) {
  box([min(side * WIDE, side * (WIDE + 0.5)), -19.0, -2.5], [max(side * WIDE, side * (WIDE + 0.5)), -16.5, -0.2]);
  box([min(side * WIDE, side * 8), -19.0, -2.5], [max(side * WIDE, side * 8), -18.55, -0.2]);
}
// Terracotta pots at the foot of the steps and on the wall
material("clay-pot") for (side = [-1, 1], p = [[0.95, FLIGHT[0] - 0.9 * DEEP * 3, FLIGHT[2] - 2.2 * HIGH], [1.55, -18.8, -0.2]]) translate([side * p[0], p[1], p[2]]) cylinder(r1 = 0.15, r2 = 0.22, h = 0.34, $fn = 12);

// The paving from the porch to the steps, and the flagstones below them, which end in half a circle of crazy paving: photographs.
// They lie just above the ground of the map, [along y, its height]
LOWER = [[-29, -2.18], [-27, -2.13], [-26, -2.08], [-25, -2.0], [-24, -1.94], [-23, -1.89], [-22, -1.84], [-21, -1.78], [-20, -1.7], [-19.5, -1.68]];
function odd(i, j) = let (v = sin(i * 127.1 + j * 311.7) * 43758.5453) v - floor(v);
FLAGS = ["paving", "worn-flagstone", "weathered-concrete"];
for (i = [0 : 8], j = [0 : 1]) let (y = -19.95 - i * 0.78, s = 0.15 * (odd(i, 3) - 0.5), a = j == 0 ? -1.2 : s + 0.02, b = j == 0 ? s - 0.02 : 1.2, z = lookup(y - 0.38, LOWER))
  material(FLAGS[floor(odd(i, j) * 2.99)]) box([a, y - 0.75, z - 0.3], [b, y, z]);
for (r = [0 : 2], k = [0 : 6]) let (in = r * 0.85 + 0.02, out = in + 0.81, a = 180 + k * 180 / 7 + 1.5, b = 180 + (k + 1) * 180 / 7 - 1.5, z = lookup(-27.2 - in, LOWER) + 0.02)
  material(FLAGS[floor(odd(k, r + 5) * 2.99)]) translate([0, -27.05, z - 0.3]) linear_extrude(0.3)
    polygon([[in * cos(a), in * sin(a)], [out * cos(a), out * sin(a)], [out * 1.02 * cos((a + b) / 2), out * 1.02 * sin((a + b) / 2)], [out * cos(b), out * sin(b)], [in * cos(b), in * sin(b)]]);  // crazy paving
for (i = [0 : 4], j = [0 : 1]) let (s = 0.2 * (odd(i, 8) - 0.5)) material(FLAGS[floor(odd(i, j + 11) * 2.99)])
  box([j == 0 ? -1.15 : s + 0.02, -7.35 - i * 0.66, -0.4], [j == 0 ? s - 0.02 : 1.15, -6.58 - i * 0.66 - 0.13, 0.13 - i * 0.012]);
