use <openheritage-1.scad>

// The Waterwheel, an iron wheel that the stream pushes round from below, and the tall boarded house of its pumps beside it.
// y runs along the stream, towards the north, and x across it from the house to the wheel. Zero is the bank north of the house.
// The circle of the wheel was fitted to the laser points of 2023 (to about 9 cm), and so was the slope of the roof (4 cm).
RADIUS = 4.9;
HUB = [3.95, -1.05, 0.53];       // the middle of the wheel
WIDE = 1.15;                     // the paddles, from the laser points
PADDLES = 40;                    // from the 9 degrees between those that can be counted in commons-167143788
FOOT = -4.6;                     // under the bed of the stream
RED = "maroon-paint";            // dull and dark in the photographs of 2025
IRON = "black-iron";
RIVER = -3.18;                   // 3 cm over the river of the map. It was lower when the photographs were taken
LEAT = -2.65;                    // and before the wheel
FLOOR = -4.6;
BOARDS = "black-iron";       // the nearest to rough, tarred boards that lie flat
function roof(x) = 4.89 + 0.592 * x;

// ---------- The wheel, with its axle along x ----------
module round_it(a) translate(HUB) rotate([a, 0, 0]) children();
for (i = [0 : PADDLES - 1]) round_it((i + 0.5) * 360 / PADDLES) {
  // Each paddle is a plate that widens outwards, held by two ribs from the thin rim.
  material(RED) translate([0, 0.02, 0]) rotate([90, 0, 0]) linear_extrude(0.03) polygon([[-0.4, RADIUS - 0.86], [0.4, RADIUS - 0.86], [WIDE / 2, RADIUS], [-WIDE / 2, RADIUS]]);
  material(IRON) for (s = [-1, 1]) bar([s * 0.05, 0.2, RADIUS - 0.84], [s * WIDE * 0.4, 0.02, RADIUS - 0.15], 0.035);
}
material(IRON) translate(HUB) rotate([0, 90, 0]) rotate(9 / 2) difference() {
  cylinder(r = RADIUS - 0.8, h = 0.13, center = true, $fn = PADDLES);
  cylinder(r = RADIUS - 0.93, h = 1, center = true, $fn = PADDLES);
}
// Eight arms, each a pair of bars with ties between, and thin rods from both ends of the axle.
material(IRON) for (i = [0 : 7]) {
  round_it(i * 45 + 8) {
    for (q = [-1, 1]) bar([0, q * 0.17, 0.3], [0, q * 0.1, RADIUS - 0.86], 0.09);
    for (z = [1.1, 1.9, 2.7, 3.5]) box([-0.05, -0.15, z], [0.05, 0.15, z + 0.1]);
  }
  for (s = [-1, 1]) round_it(i * 45 + 22 + s * 8) bar([s * 1.25, 0, 0.12], [s * 0.05, 0, RADIUS - 0.86], 0.035);
}
translate(HUB) rotate([0, 90, 0]) {
  material(IRON) turned([[0, -0.62], [0.24, -0.6], [0.27, -0.24], [0.44, -0.22], [0.44, 0.22], [0.27, 0.24], [0.24, 0.6], [0, 0.62]], 16);
  material(RED) turned([[0, -1.72], [0.12, -1.72], [0.13, -1.45], [0.17, -1.4], [0.235, -0.6], [0.235, 0.6], [0.17, 1.4], [0.13, 1.45], [0.12, 1.72], [0, 1.72]], 16);
}

// ---------- The pit it turns in ----------
// Drawn flat as [distance along the stream, height], then given a thickness across it.
module along(from, to) translate([from, 0, 0]) rotate([90, 0, 90]) linear_extrude(to - from) children();
// The far side: a thick concrete wall that carries the axle and slopes off at both ends.
material("weathered-concrete") {
  along(5, 5.75) polygon([[-4.2, FLOOR], [1.7, FLOOR], [1.7, -0.75], [0, 0.32], [-2.1, 0.32], [-4.2, -0.95]]);
  along(4.94, 5.81) polygon([[1.76, -0.78], [1.76, -0.62], [0, 0.45], [-2.1, 0.45], [-4.26, -0.82], [-4.26, -0.98], [-2.1, 0.3], [0, 0.3]]);
  // Ledges beside the water, on both sides.
  along(4.62, 5.1) translate([-4.6, FLOOR]) square([8, RIVER + 0.34 - FLOOR]);
  along(3, 3.3) translate([-4.6, FLOOR]) square([8, RIVER + 0.34 - FLOOR]);
}
// Brick wings with mossy tops turn away from the stream and run down into the bank. The one upstream is a guess.
for (w = [[[5.3, 1.5], [8.2, 4.1]], [[8.1, -6.6], [5.3, -4]]]) let (long = norm(w[1] - w[0]), up = w[0][0] < w[1][0]) {
  stand(w[0], w[1]) material("worn-brick") slab(0.36) polygon([[0, FLOOR], [long, FLOOR], [long, up ? -2.4 : -0.9], [0, up ? -0.9 : -2.4]]);
  stand(w[0], w[1]) material("mossy-clay-tile") translate([0, -0.05, 0]) slab(0.46) polygon([[0, up ? -0.92 : -2.42], [long, up ? -2.42 : -0.92], [long, up ? -2.3 : -0.8], [0, up ? -0.8 : -2.3]]);
}
// The side of the house: a brick wall under a concrete platform, with the other bearing on it.
material("worn-brick") { box([1.8, -4.4, FOOT], [3.06, 0.9, 0.42]); box([1.9, 0.8, FOOT], [3.06, 3.3, -0.1]); box([-0.8, 2, -1.4], [3, 3.3, -0.1]); box([2.7, 3.2, FOOT], [3.06, 4.6, -1.5]); }
material("concrete") { box([1.8, -4.45, 0.38], [3.14, 0.95, 0.56]); box([1.8, 0.8, -0.14], [3.14, 3.4, 0.02]); box([-0.9, 2, -0.14], [3.14, 3.4, 0.02]); }
for (x = [5.28, 2.62]) material(RED) { box([x - 0.16, HUB[1] - 0.32, 0.35], [x + 0.16, HUB[1] + 0.32, 0.56]); box([x - 0.13, HUB[1] - 0.2, 0.5], [x + 0.13, HUB[1] + 0.2, 0.76]); }
railings([[3.08, -0.6, 0.56], [3.08, 0.88, 0.56]], height = 1.1, gap = 0.5, post = 1, heads = "none", iron = "aluminium");
railings([[3.08, 1, 0.02], [3.08, 3.34, 0.02], [0.6, 3.34, 0.02]], height = 1.1, gap = 0.16, heads = "none", iron = "aluminium");
material("dark-timber") box([2.92, 1.5, 0], [3, 1.58, 1.9]);
material("cream-paint") box([2.86, 1.2, 1], [2.91, 1.88, 1.85]);

// ---------- The water ----------
// The channel bends in from the river and out to it again. Its line is the lowest ground in the laser survey.
// Its two ends dip, under the ground and under the river.
module stream(path, wide, tops) for (i = [0 : len(path) - 2]) hull() for (k = [i, i + 1]) translate([path[k][0], path[k][1], tops[k] - 1]) cylinder(d = wide, h = 1, $fn = 14);
function here(e, n) = [0.917 * e - 0.399 * n, 0.399 * e + 0.917 * n];      // from metres east and north
material("still-water") {
  stream([here(-5, -15), here(-2, -12.8), here(0.2, -10.5), here(1.3, -8), [4, -5.6], [4, -4.4]], 2.3, [LEAT - 0.5, LEAT, LEAT, LEAT, LEAT, LEAT]);
  translate([3, -4.8, LEAT - 1]) cube([2, 2.6, 1]);
  translate([3, -2.3, RIVER - 1]) cube([2, 6.4, 1]);
  translate([2.5, 2.4, RIVER - 1]) cube([3.3, 2.4, 1]);
  // Below the wheel it widens into the river, and ends just under its surface.
  hull() {
    for (p = [[3, 2.4], [3, 8], [3.4, 12], [3.7, 13.3], [9, 8.2], [8.8, 6], [8.1, 4.2], [5.3, 1.6]]) translate([p[0], p[1], FLOOR]) cube([0.01, 0.01, RIVER - 0.01 - FLOOR]);
    for (p = [[4.3, 13.9], [9.6, 8.8]]) translate([p[0], p[1], FLOOR]) cube([0.01, 0.01, RIVER - 0.15 - FLOOR]);
  }
}
// It pours down to the wheel between the ledges.
material("white-water") hull() { translate([3.3, -2.4, LEAT - 0.3]) cube([1.32, 0.15, 0.32]); translate([3.3, -1.4, RIVER - 0.3]) cube([1.32, 0.3, 0.33]); }

// ---------- The pump house: one long slope of roof, with its tall side towards the wheel ----------
EAST = 1.95; WEST = -3.65; STEP = -0.85;     // STEP is where the lower, western part begins to stand back
NORTH = 2.1; BACK = 0.45; SOUTH = -3.8;
PLAN = [[WEST, SOUTH], [EAST, SOUTH], [EAST, NORTH], [STEP, NORTH], [STEP, BACK], [WEST, BACK]];
LOW = -1.2;                                  // where the boards begin. Below is brick
module under_roof(grow = 0) translate([0, 20, 0]) rotate([90, 0, 0]) linear_extrude(40) polygon([[-9, -9], [9, -9], [9, roof(9) - 0.16 + grow], [-9, roof(-9) - 0.16 + grow]]);
intersection() {
  union() {
    material("old-brick") translate([0, 0, FOOT]) linear_extrude(LOW - FOOT) polygon(PLAN);
    // Weatherboards, each leaning out over the one below, rough and not quite even.
    uneven = rands(-1, 1, 70, 8);
    material(BOARDS) for (i = [0 : 33]) let (z = LOW + i * 0.21) hull() {
      translate([0, 0, z + 0.025 * uneven[i]]) linear_extrude(0.03) offset(delta = 0.055 + 0.02 * uneven[i + 30]) polygon([[STEP, SOUTH], [EAST, SOUTH], [EAST, NORTH], [STEP, NORTH]]);
      translate([0, 0, z + 0.2]) linear_extrude(0.02) polygon([[STEP, SOUTH], [EAST, SOUTH], [EAST, NORTH], [STEP, NORTH]]);
    }
    material(BOARDS) for (i = [0 : 21]) let (z = LOW + i * 0.21) hull() {
      translate([0, 0, z + 0.025 * uneven[i]]) linear_extrude(0.03) offset(delta = 0.055 + 0.02 * uneven[i + 30]) polygon([[WEST, SOUTH], [STEP + 0.2, SOUTH], [STEP + 0.2, BACK], [WEST, BACK]]);
      translate([0, 0, z + 0.2]) linear_extrude(0.02) polygon([[WEST, SOUTH], [STEP + 0.2, SOUTH], [STEP + 0.2, BACK], [WEST, BACK]]);
    }
    material("black-iron") {
      for (p = [[EAST, NORTH], [EAST, SOUTH], [WEST, SOUTH], [WEST, BACK], [STEP, NORTH]]) translate([p[0], p[1], LOW]) translate([-0.06, -0.06, 0]) cube([0.12, 0.12, 8]);
      translate([EAST, 0.1, LOW]) cube([0.05, 0.05, 8]);
    }
  }
  material(BOARDS) under_roof();
}
module slope(grow, from, to) intersection() {
  difference() { under_roof(to); under_roof(from); }
  translate([0, 0, -9]) linear_extrude(30) offset(delta = grow) polygon(PLAN);
}
material("mossy-clay-tile") slope(0.19, 0, 0.1);
material("cream-paint") difference() { slope(0.21, -0.1, 0.06); translate([0, 0, -9]) linear_extrude(30) offset(delta = 0.17) polygon(PLAN); }

// On the side of the wheel: a small closed hatch, and a window low down. Their places are judged by eye.
stand([EAST, SOUTH], [EAST, NORTH]) {
  translate([2.5, -0.02, 2.3]) { material("black-iron") box([-0.55, -0.06, 0], [0.55, 0.05, 0.65]); material(BOARDS) for (s = [-1, 1]) box([s * 0.26 - 0.22, -0.08, 0.06], [s * 0.26 + 0.22, 0, 0.59]); }
  translate([2.1, 0.02, 0.62]) { material("black-iron") box([-0.5, -0.09, -0.06], [0.5, 0, 0.86]); translate([0, -0.1, 0]) casement_window(0.88, 0.8, lights = 2, panes = [1, 1], frame = "grey-paint"); }
}

// The way in, on the side of the path: wide dark doors, a notice behind glass, and a brick floor between low walls.
stand([WEST, BACK], [WEST, SOUTH]) {
  translate([2.25, -0.05, 0.1]) { material("black-iron") box([-1.08, -0.05, 0], [1.08, 0.05, 2.03]); material("black-boards") for (s = [-1, 1]) box([s * 0.5 - 0.48, -0.08, 0.02], [s * 0.5 + 0.48, 0, 1.95]); }
  translate([0.62, -0.05, 0.95]) { material("black-iron") box([-0.4, -0.05, 0], [0.4, 0.05, 0.85]); material("window-glass") box([-0.35, -0.07, 0.05], [0.35, 0, 0.8]); }
}
material("old-brick") { box([-7.2, -2.9, -3], [WEST, -0.6, 0.34]); box([-6.6, -3.15, -3], [WEST - 0.2, -2.9, 0.75]); }
// A well beside it, in a brick kerb with a stone rim, and a dark mesh over it.
material("worn-brick") box([-7.4, -0.5, -3], [-4.5, 2, 0.8]);
material("york-stone") difference() { box([-7.45, -0.55, 0.78], [-4.45, 2.05, 0.86]); box([-7.15, -0.25, 0.7], [-4.75, 1.75, 1]); }
material("basalt") box([-7.15, -0.25, 0.7], [-4.75, 1.75, 0.83]);
material("iron") { for (x = [-7.1 : 0.58 : -4.7]) box([x, -0.25, 0.8], [x + 0.05, 1.75, 0.86]); box([-7.15, 0.72, 0.8], [-4.75, 0.78, 0.86]); }
railings([[-6.6, 3.9, 0.3], [-0.6, 3.34, 0.02]], height = 1.05, gap = 0.16, heads = "none");
