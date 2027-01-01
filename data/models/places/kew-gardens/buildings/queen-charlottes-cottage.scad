// Queen Charlotte's Cottage. Lengths are in metres, and zero is the grass beside it, 7.3 m above sea level.
// y runs along the ridge, about north, and the front with the two doors faces +x, about east.
// The thatch is from the laser points: ridges, slopes, eaves and the edges of every roof. Walls stand back under it, and where
// they are, with doors, windows, timbers and steps, is measured from photographs of the front.

use <openheritage-1.scad>

BRICK = "worn-brick";
OAK = "black-boards";
THATCH = "dark-thatch";
CAP = "thatch";
FRAME = "dark-timber";

// Half the thatch, as [distance from the ridge, height]. Laser points.
MAIN = [[0, 9.03], [0.35, 8.82], [0.8, 8.35], [1.3, 7.79], [1.8, 7.3], [2.3, 6.87], [2.65, 6.6], [2.82, 6.42]];
CROSS = [[0, 9.2], [0.3, 9.06], [0.75, 8.7], [1.25, 8.27], [1.75, 7.82], [2.25, 7.45], [2.75, 7.06], [3.1, 6.8], [3.3, 6.58]];
MAIN_END = [-10.95, 11.05];   // the tips of the main roof, laser points
CROSS_END = 5.35;             // the tip of each gable, laser points
EAVES_E = 5.62;               // edge of the thatch over the doors, laser points
EAVES_W = 5.4;
PORCH = [1.35, 7.0, 3.98];    // thatch over a door: inner and outer edge, and height at the edge; laser points
PORCH_TOP = 6.15;

WALL = 2.3;                   // the main walls, from the middle; photographs
WALL_END = [-9.5, 9.7];       // OpenStreetMap and photographs
GABLE_X = 4.85;               // the wall with the two big windows
GABLE_Y = 2.25;
DOOR_X = 5.2;                // the walls with the doors
DOOR_Y = 6.3;
DOORS = [-4.25, 4.3];

// A skin of thatch: rows of points on its top, and how thick it is straight down
module skin(rows, t) {
  n = len(rows);
  m = len(rows[0]);
  top = [for (r = rows) each r];
  k = n * m;
  function at(i, j) = i * m + j;
  polyhedron(concat(top, [for (p = top) p - [0, 0, t]]), concat(
    [for (i = [0 : n - 2], j = [0 : m - 2]) each [[at(i, j), at(i + 1, j + 1), at(i + 1, j)], [at(i, j), at(i, j + 1), at(i + 1, j + 1)]]],
    [for (i = [0 : n - 2], j = [0 : m - 2]) each [[k + at(i, j), k + at(i + 1, j), k + at(i + 1, j + 1)], [k + at(i, j), k + at(i + 1, j + 1), k + at(i, j + 1)]]],
    [for (i = [0 : n - 2]) each [[at(i, 0), at(i + 1, 0), k + at(i + 1, 0)], [at(i, 0), k + at(i + 1, 0), k + at(i, 0)],
      [at(i, m - 1), k + at(i + 1, m - 1), at(i + 1, m - 1)], [at(i, m - 1), k + at(i, m - 1), k + at(i + 1, m - 1)]]],
    [for (j = [0 : m - 2]) each [[at(0, j), k + at(0, j + 1), at(0, j + 1)], [at(0, j), k + at(0, j), k + at(0, j + 1)],
      [at(n - 1, j), at(n - 1, j + 1), k + at(n - 1, j + 1)], [at(n - 1, j), k + at(n - 1, j + 1), k + at(n - 1, j)]]]));
}
function both(half) = concat([for (i = [len(half) - 1 : -1 : 1]) [-half[i][0], half[i][1]]], half);
function at_slope(half, d) = lookup(d, half);

// A pitched roof along y whose ends droop forward over the gable: [distance back from the tip, height the ridge is cut to]
DROOP = [[0, 7.85], [0.3, 8.1], [0.65, 8.42], [1.0, 8.74], [1.4, 8.98], [1.9, 9.3]];
module roof(half, y0, y1, shear, lift = 0, t = 0.36) {
  prof = both(half);
  rows = concat([for (d = DROOP) [for (p = prof) [p[0], y0 + d[0] + shear * abs(p[0]) * (1 - d[0] / 2), min(p[1], d[1] + lift)]]],
    [for (i = [len(DROOP) - 1 : -1 : 0]) let (d = DROOP[i]) [for (p = prof) [p[0], y1 - d[0] - shear * abs(p[0]) * (1 - d[0] / 2), min(p[1], d[1] + lift)]]]);
  skin([for (r = rows) [for (i = [len(r) - 1 : -1 : 0]) r[i]]], t);
}
// The raised cap along a ridge, with its edge cut in points
module ridge_cap(half, y0, y1, w = 0.85, tooth = 0.55) {
  n = round((y1 - y0) / tooth);
  s = (y1 - y0) / n;
  xs = [0, 0.35, w];
  prof = both([for (x = xs) [x, at_slope(half, x) + 0.09]]);
  skin([for (y = [y0, y1]) [for (i = [len(prof) - 1 : -1 : 0]) [prof[i][0], y, prof[i][1]]]], 0.2);
  for (side = [-1, 1], i = [0 : n - 1]) let (y = y0 + i * s, a = w - 0.02, b = w + 0.32,
      p = [[side * a, y, at_slope(half, a) + 0.09], [side * a, y + s, at_slope(half, a) + 0.09], [side * b, y + s * 0.72, at_slope(half, b) + 0.08]],
      q = [for (v = p) v - [0, 0, 0.22]])
    polyhedron(concat(p, q), side > 0 ? [[0, 1, 2], [5, 4, 3], [0, 3, 4, 1], [1, 4, 5, 2], [2, 5, 3, 0]] : [[2, 1, 0], [3, 4, 5], [1, 4, 3, 0], [2, 5, 4, 1], [0, 3, 5, 2]]);
}

// Thatch over a door, on the +x side and the +y side: three slopes that run up under the main eaves
function porch_z(x, y, edge) = min(PORCH_TOP - 0.25 * abs(y - 4) / 2, PORCH[2] + 0.88 * (edge - x), PORCH[2] + 0.98 * (PORCH[1] - y), PORCH[2] + 1.3 * (y - PORCH[0]));
module porch_roof(edge) {
  xs = [edge, edge - 0.14, edge - 0.6, edge - 1.1, edge - 1.6, edge - 2.1, edge - 2.45, edge - 2.8, 2.1];
  ys = [PORCH[0], PORCH[0] + 0.14, 1.9, 2.3, 2.7, 3.1, 3.6, 4.2, 4.8, 5.3, 5.8, 6.3, PORCH[1] - 0.14, PORCH[1]];
  function drop(x, y) = (x == edge ? 0.1 : 0) + (y == ys[0] || y == PORCH[1] ? 0.1 : 0);
  material(THATCH) skin([for (x = xs) [for (y = ys) [x, y, porch_z(x, y, edge) - drop(x, y)]]], 0.3);
  // the small cap at its top, cut in points
  cx = [edge - 1.75, edge - 2.1, edge - 2.45, edge - 2.8];
  material(CAP) skin([for (i = [0 : 3]) [for (v = [-0.75, -0.45, 0, 0.45, 0.75]) let (x = cx[i] - (i == 0 ? (abs(v) == 0.45 ? -0.22 : 0.1) : 0)) [x, 4.25 + v, porch_z(x, 4.25 + v, edge) + 0.07]]], 0.2);
}

// Timbers on a wall in stand(): from one point to another, [along, height]
module timber(a, b, w = 0.13, out = 0.035) {
  d = b - a;
  translate([a[0], -out, a[1]]) rotate([0, -atan2(d[1], d[0]), 0]) translate([0, 0, -w / 2]) cube([norm(d), out + 0.05, w]);
}
// Upright timbers between two points of the wall, thick ones at every fourth
module studs(x0, x1, z0, z1, n) for (i = [0 : n]) timber([x0 + (x1 - x0) * i / n, z0], [x0 + (x1 - x0) * i / n, z1], i % 4 ? 0.09 : 0.15);
module framing(long) material(OAK) {
  n = max(2, round(long / 0.43));
  studs(0.1, long - 0.1, 0.15, 6.4, n);
  timber([0, 3.05], [long, 3.05], 0.16);
  timber([0, 0.22], [long, 0.22], 0.16);
  timber([0.1, 3.75], [min(long - 0.1, 1.45), 6.2], 0.14, 0.05);
  if (long > 2.4) { timber([1.65, 3.5], [3, 6], 0.14, 0.05); timber([0.5, 0.9], [1.7, 2.95], 0.14, 0.05); timber([1.9, 0.9], [3, 2.75], 0.14, 0.05); }
  else timber([0.15, 1.9], [long - 0.1, 0.5], 0.14, 0.05);
}
module hood(w, deep = 0.3) {
  material(OAK) {
    translate([-w / 2, 0, 0]) rotate([90, 0, 90]) linear_extrude(w) polygon([[0.05, 0.16], [-deep, 0], [-deep, -0.05], [0.05, -0.05]]);
    for (s = [-1, 1]) translate([s * (w / 2 - 0.12) - 0.05, -0.16, -0.2]) cube([0.1, 0.2, 0.2]);
    translate([-w / 2 - 0.12, -0.06, -0.24]) cube([w + 0.24, 0.1, 0.12]);
  }
}
// Three lights with a cross bar, and small square panes in lead
module big_window(w, h, bar) casement_window(w, h, lights = 3, panes = [4, 7], transom = bar, top = [4, bar / h > 0.6 ? 3 : 7], frame = FRAME, depth = 0.07);

module door() {
  translate([0, 0, 0.27]) {
    material(OAK) { for (s = [-1, 1]) translate([s * 0.62 - 0.09, -0.05, 0]) cube([0.18, 0.12, 2.3]); translate([-0.7, -0.05, 2.12]) cube([1.4, 0.12, 0.2]); }
    material("dark-timber") { for (i = [0 : 4]) translate([-0.53 + i * 0.212, -0.02 - 0.008 * (i % 2), 0]) cube([0.206, 0.06, 2.14]); }
    material("black-iron") for (z = [0.45, 1.75]) translate([-0.5, -0.045, z]) cube([0.8, 0.02, 0.05]);
    translate([0, 0, 2.4]) hood(1.6);
  }
  material("worn-grey-stone") { box([-1.15, -0.55, -0.6], [1.15, 0.05, 0.27]); box([-1.4, -0.95, -0.6], [1.4, 0.05, 0.13]); }
}

// The walls
material(BRICK) {
  box([-WALL, WALL_END[0], -0.5], [WALL, WALL_END[1], 6.3]);
  for (r = [0, 180]) rotate(r) translate([0, r ? -WALL_END[0] : WALL_END[1], 0]) rotate([90, 0, 0]) linear_extrude(0.5)
    polygon([[-WALL, 6.2], [WALL, 6.2], [WALL, 6.5], [1.2, 7.75], [-1.2, 7.75], [-WALL, 6.5]]);
  box([-GABLE_X, -GABLE_Y, -0.5], [GABLE_X, GABLE_Y, 6.9]);
  translate([-GABLE_X, 0, 0]) rotate([90, 0, 90]) linear_extrude(2 * GABLE_X) polygon([[-GABLE_Y, 6.8], [GABLE_Y, 6.8], [GABLE_Y, 7.2], [0.45, 8.6], [-0.45, 8.6], [-GABLE_Y, 7.2]]);
  for (s = [-1, 1]) box([-4.85, s > 0 ? GABLE_Y - 0.1 : -DOOR_Y, -0.5], [DOOR_X, s > 0 ? DOOR_Y : 0.1 - GABLE_Y, 4.2]);
}
// A low plinth
material(BRICK) {
  box([-4.92, -DOOR_Y - 0.07, -0.5], [DOOR_X + 0.07, 1 - DOOR_Y, 0.2]);
  box([-4.92, DOOR_Y - 1, -0.5], [DOOR_X + 0.07, DOOR_Y + 0.07, 0.2]);
  for (s = [-1, 1]) box([0, s > 0 ? GABLE_Y : -DOOR_Y, -0.5], [DOOR_X + 0.07, s > 0 ? DOOR_Y : -GABLE_Y, 0.2]);
  box([0, -GABLE_Y - 0.1, -0.5], [GABLE_X + 0.07, GABLE_Y + 0.1, 0.2]);
}

// The thatch
material(THATCH) {
  roof(MAIN, MAIN_END[0], MAIN_END[1], 0.2);
  rotate(-90) roof(CROSS, -CROSS_END, CROSS_END, 0.1, 0.3);
}
material(CAP) {
  ridge_cap(MAIN, MAIN_END[0] + 1.5, -1.3);
  ridge_cap(MAIN, 1.3, MAIN_END[1] - 1.5);
  rotate(-90) ridge_cap(CROSS, -CROSS_END + 1.5, CROSS_END - 1.5, 0.5);
}
for (s = [0, 1]) mirror([0, s, 0]) { porch_roof(EAVES_E); mirror([1, 0, 0]) porch_roof(EAVES_W); }

// The gables: dark boards under the edge of the thatch, timbers and the tall window
module gable_front() {
  mid = 2.5;
  stand([GABLE_X, -mid], [GABLE_X, mid]) {
    material(OAK) {
      for (i = [-4 : 4]) let (d = i * 0.24, x = i * 0.42) if (abs(x) < 1.8) timber([mid + x, 6.2], [mid + x, 6.55 + min(1.75, (GABLE_Y - abs(x)) * 0.95)], 0.08);
      timber([mid - GABLE_Y, 6.2], [mid + GABLE_Y, 6.2], 0.14);
      timber([mid - GABLE_Y, 3.85], [mid + GABLE_Y, 3.85], 0.14);
      for (s = [-1, 1]) {
        timber([mid + s * (GABLE_Y - 0.08), 3.85], [mid + s * (GABLE_Y - 0.08), 7.2], 0.16);
        for (x = [1.05, 1.42, 1.8]) timber([mid + s * x, 3.85], [mid + s * x, 6.2], x < 1.1 ? 0.14 : 0.08);
        timber([mid + s * 1.05, 5.95], [mid + s * 2.0, 4.1], 0.1, 0.05);
      }
    }
  }
  // boards under the thatch
  material(OAK) for (s = [-1, 1]) translate([GABLE_X + 0.08, 0, 0]) rotate([90, 0, 90]) linear_extrude(0.06)
    polygon([[0, 8.32], [s * 0.5, 8.32], [s * 3.1, 6.4], [s * 3.1, 6.12], [s * 2.75, 6.12], [s * 0.6, 7.95], [0, 8.05]]);
  stand([GABLE_X, -mid], [GABLE_X, mid]) translate([mid, 0, 3.93]) big_window(1.92, 2.2, 1.5);
}
module gable_side() material(OAK) for (s = [-1, 1]) stand(s > 0 ? [GABLE_X, GABLE_Y] : [WALL, -GABLE_Y], s > 0 ? [WALL, GABLE_Y] : [GABLE_X, -GABLE_Y]) studs(0.1, GABLE_X - WALL - 0.1, 3.7, 6.7, 6);

module ground_window() stand([GABLE_X, -2.5], [GABLE_X, 2.5]) translate([2.5, 0, 0.62]) { big_window(1.92, 2.5, 1.26); translate([0, 0, 2.6]) hood(2.15); }

gable_front();
gable_side();
ground_window();
for (y = DOORS) stand([DOOR_X, y - 2], [DOOR_X, y + 2]) translate([2, 0, 0]) door();
// the side window of the left hand door's room
stand([2, -DOOR_Y], [5, -DOOR_Y]) translate([1.25, 0, 0.85]) casement_window(0.95, 2.0, lights = 2, panes = [3, 9], frame = FRAME, depth = 0.06);

stand([WALL, WALL_END[0]], [WALL, -DOOR_Y]) framing(-DOOR_Y - WALL_END[0]);
stand([WALL, DOOR_Y], [WALL, WALL_END[1]]) translate([WALL_END[1] - DOOR_Y, 0, 0]) mirror([1, 0, 0]) framing(WALL_END[1] - DOOR_Y);

// Chimneys. Laser points hit their tops
translate([0, -3.25, 8.6]) { chimney_stack([0.72, 0.72], 1.35, stone = BRICK, pots = 1, pot_height = 0.6); material("lead") box([-0.5, -0.5, 0.1], [0.5, 0.5, 0.5]); }
translate([0.05, 2.95, 8.6]) { chimney_stack([0.72, 0.9], 1.55, stone = BRICK, pots = 3, pot_height = 0.5); material("lead") box([-0.5, -0.6, 0.1], [0.5, 0.6, 0.5]); }

// The back and the two ends. No photograph shows them, so their timbers are a guess from the front, and they have no windows here
stand([-WALL, -DOOR_Y], [-WALL, WALL_END[0]]) framing(-DOOR_Y - WALL_END[0]);
stand([-WALL, WALL_END[1]], [-WALL, DOOR_Y]) framing(WALL_END[1] - DOOR_Y);
for (r = [0, 1]) stand(r ? [WALL, WALL_END[1]] : [-WALL, WALL_END[0]], r ? [-WALL, WALL_END[1]] : [WALL, WALL_END[0]]) framing(2 * WALL);
stand([-GABLE_X, GABLE_Y], [-GABLE_X, -GABLE_Y]) material(OAK) {
  for (i = [0 : 10]) let (x = 0.1 + i * 0.43, up = min(8.1, 6.4 + (GABLE_Y - abs(x - GABLE_Y)) * 0.95)) timber([x, 3.85], [x, up], i % 5 ? 0.09 : 0.15);
  for (z = [3.85, 6.2]) timber([0, z], [2 * GABLE_Y, z], 0.14);
}
