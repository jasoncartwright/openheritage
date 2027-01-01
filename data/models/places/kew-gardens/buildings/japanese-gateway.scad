// The Japanese Gateway, Chokushi-Mon. Lengths are in metres, and zero is the paving at the foot of its mound, 9.7 m above
// sea level. x runs along the main ridge and y through the gate, with the front (-y) to the south-south-west.
// Both roofs follow the laser points, as does the top of the railing. Posts, beams and carvings are measured from
// photographs, with a camera worked out from the corners of the roof. The carvings are only hinted at.

use <openheritage-1.scad>

COPPER = "dark-clay-tile";     // brown copper shingles in thin courses: the nearest pattern there is
TILE = "slate";
WOOD = "maroon-paint";
CARVED = "dark-timber";
BRASS = "brown-bronze";
TIPS = "warm-cream-paint";
PENDANT = "carriage-maroon";

// Half of each roof, as [distance from its middle, height]. Laser points.
WAVE = [[0, 5.82], [0.3, 5.8], [0.6, 5.74], [0.9, 5.66], [1.2, 5.55], [1.5, 5.41], [1.8, 5.25], [2.1, 5.08], [2.4, 4.92], [2.7, 4.79], [3, 4.69], [3.35, 4.59], [3.7, 4.51], [4.05, 4.45]];
MAIN = [[0, 6.62], [0.3, 6.5], [0.6, 6.27], [0.9, 6.07], [1.2, 5.87], [1.5, 5.68], [1.8, 5.5], [2.1, 5.32], [2.4, 5.14], [2.7, 4.98], [3, 4.84], [3.4, 4.69], [3.75, 4.57]];
DEEP = 3.85;              // half the lower roof, through the gate
GABLE = 3.3;              // half the main roof, along its ridge
// How far the main roof rolls down at its two ends, by distance from the ridge; photographs
ROLL = [[0, 0.1], [0.3, 0.4], [0.7, 0.45], [1.3, 0.43], [1.9, 0.34], [2.5, 0.19], [3, 0.06], [3.75, 0]];
THICK = 0.4;              // the built-up edge of the roof, photographs
RIDGE = 7.18;             // top of the ridge tiles

POST = [2.35, 1.9];       // middles of the corner posts; photographs
RAIL = [1.58, 1.81];      // the beam at waist height
BEAM = [3.0, 3.25];       // the beams on the posts
FENCE = [4.45, 3.88];     // railing, laser points and OpenStreetMap
FENCE_TOP = 1.04;         // laser points

function wave(x) = lookup(abs(x), WAVE);
function main(y) = lookup(abs(y), MAIN);
function both(half) = concat([for (i = [len(half) - 1 : -1 : 1]) -half[i][0]], [for (p = half) p[0]]);

// A skin with its top through rows of points, t thick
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
// The lower roof, a wave across the gate that turns up a little at its corners. in: how much smaller, down: how much lower
module lower(in, down, t) {
  ys = [-1, -0.75, 0, 0.75, 1];
  skin([for (x = [for (v = both(WAVE)) -v]) [for (v = [for (q = ys) q]) let (X = x * (1 - in / 4.05), Y = v * (DEEP - in))
    [X, Y, wave(X) - down + 0.1 * pow(abs(v), 3) * pow(abs(x) / 4.05, 4)]]], t);
}
// The main roof ends where it comes down on the wave. foot: how far from the ridge that is
DOWN = [for (i = [len(MAIN) - 1 : -1 : 0]) [MAIN[i][1], MAIN[i][0]]];
function foot(x) = min(3.75, lookup(wave(x) - 0.06, DOWN));
module upper(in, down, t) skin([for (x = [for (i = [3.3, 3.12, 2.9, 2.6, 2.1, 1.5, 0.9, 0, -0.9, -1.5, -2.1, -2.6, -2.9, -3.12, -3.3]) sign(i) * min(abs(i), GABLE - in)]) [for (v = [-1, -0.8, -0.6, -0.4, -0.22, -0.1, 0, 0.1, 0.22, 0.4, 0.6, 0.8, 1]) let (y = v * foot(x)) [x, y, main(y) - down - lookup(abs(x), [[2.55, 0], [2.9, 0.25], [3.12, 0.6], [3.3, 1]]) * lookup(abs(y), ROLL)]]], t);

// An upright board whose top and foot follow the wave: how far below the roof, and between which distances from the middle
module wave_board(a, b, x0, x1, t, n = 16) {
  xs = [for (i = [0 : n]) x0 + (x1 - x0) * i / n];
  rotate([90, 0, 0]) linear_extrude(t, center = true) polygon(concat([for (x = xs) [x, wave(x) - a]], [for (i = [n : -1 : 0]) [xs[i], wave(xs[i]) - b]]));
}

// Pierced carving, as rings and leaves, w wide and h high, standing on 0 and facing -y
module carving(w, h, size = 0.3, t = 0.1) {
  nx = max(1, round(w / size));
  nz = max(1, round(h / size));
  sx = w / nx;
  sz = h / nz;
  material(CARVED) translate([-w / 2, t / 2, 0]) rotate([90, 0, 0]) linear_extrude(t) intersection() {
    square([w, h]);
    union() for (i = [0 : nx - 1], j = [0 : nz - 1]) translate([(i + 0.5) * sx, (j + 0.5) * sz]) scale([sx / size, sz / size]) rotate(i * 47 + j * 31) {
      difference() { circle(size * 0.66, $fn = 5); translate([size * 0.08, 0]) circle(size * 0.4, $fn = 4); }
    }
  }
}
module brass(a, b) material(BRASS) box(a, b);

// The roofs
material(COPPER) { lower(0, 0, THICK); upper(0, 0, THICK - 0.04); }
material(WOOD) lower(0.35, THICK - 0.05, 0.25);

// The main ridge: rows of tiles, with an ornament at each end
material(TILE) {
  box([-GABLE + 0.3, -0.17, 6.3], [GABLE - 0.3, 0.17, RIDGE - 0.1]);
  box([-GABLE + 0.3, -0.24, 6.3], [GABLE - 0.3, 0.24, 6.62]);
  translate([0, 0, RIDGE - 0.1]) rotate([0, 90, 0]) cylinder(r = 0.14, h = 2 * GABLE - 0.6, center = true, $fn = 8);
  for (s = [-1, 1], i = [0 : 12]) translate([-2.85 + i * 5.7 / 12, s * 0.202, 6.83]) rotate([90, 0, 0]) cylinder(r = 0.13, h = 0.06, center = true, $fn = 5);
}
module ornament(h) material(TILE) {
  rotate([90, 0, 90]) linear_extrude(0.3) polygon([[-0.42, 0], [0.42, 0], [0.3, h * 0.3], [0.2, h * 0.62], [0.3, h * 0.72], [0, h * 0.9], [-0.3, h * 0.72], [-0.2, h * 0.62], [-0.3, h * 0.3]]);
  for (y = [-0.24, 0, 0.24]) translate([-0.12, y, h * (y ? 0.8 : 0.97)]) rotate([0, 90, 0]) cylinder(r = 0.085, h = 0.5, $fn = 6);
  for (y = [-0.3, 0.3]) translate([0.3, y, 0.16]) rotate([0, 90, 0]) cylinder(r = 0.13, h = 0.08, $fn = 6);
}
for (r = [0, 180]) rotate(r) { translate([GABLE - 0.38, 0, 6.55]) ornament(0.86); material(COPPER) box([GABLE - 0.45, -0.34, 6.2], [GABLE - 0.04, 0.34, 6.56]); };
// A lower ridge over each wave, on a block of copper at its front
for (r = [90, -90]) rotate(r) {
  material(TILE) {
    box([0.9, -0.13, 5.7], [DEEP - 0.35, 0.13, 6.02]);
    translate([0.9, 0, 6.02]) rotate([0, 90, 0]) cylinder(r = 0.1, h = DEEP - 1.25, $fn = 8);
    for (s = [-1, 1], i = [0 : 5]) translate([1.3 + i * 0.38, s * 0.162, 5.94]) rotate([90, 0, 0]) cylinder(r = 0.1, h = 0.06, center = true, $fn = 5);
  }
  material(COPPER) { box([DEEP - 0.62, -0.5, 5.6], [DEEP - 0.1, 0.5, 5.88]); box([DEEP - 0.58, -0.4, 5.8], [DEEP - 0.06, 0.4, 5.98]); }
  translate([DEEP - 0.45, 0, 5.93]) scale([0.9, 0.85, 0.5]) ornament(0.88);
}

// The gables at each end of the main roof
for (r = [0, 180]) rotate(r) {
  material(CARVED) translate([2.45, 0, 0]) rotate([90, 0, 90]) linear_extrude(0.1) polygon(concat([[-2.9, 4.5]], [for (y = both(MAIN)) if (abs(y) < 2.9) [y, main(y) - 0.3]], [[2.9, 4.5]]));
  material(WOOD) translate([2.95, 0, 0]) rotate([90, 0, 90]) linear_extrude(0.12) polygon(concat([for (y = both(MAIN)) if (abs(y) < 3.1) [y, main(y) - lookup(abs(y), ROLL) - 0.32]], [for (i = [len(MAIN) - 1 : -1 : -len(MAIN) + 1]) let (y = sign(i) * MAIN[abs(i)][0]) if (abs(y) < 3.1) [y, main(y) - lookup(abs(y), ROLL) - 0.66]]));
  material(WOOD) box([2.5, -2.1, 4.7], [2.68, 2.1, 4.9]);
  // the carved bird in the gable
  translate([2.62, 0, 4.92]) rotate(90) carving(1.5, 0.6, 0.5, 0.12);
  material(BRASS) { box([3.04, -0.25, 5.6], [3.1, 0.25, 5.95]); for (s = [-1, 1]) translate([3.05, s * 1.75, 4.9]) rotate([s * -27, 0, 0]) cube([0.07, 0.5, 0.22], center = true); }
}

// Under the front and the back of the wave: a curved board with hanging carvings
module red_drop(w, h) material(PENDANT) rotate([90, 0, 0]) linear_extrude(0.07, center = true) polygon([[-w, 0.05], [w, 0.05], [w * 0.62, -h * 0.45], [w * 0.3, -h * 0.6], [0, -h], [-w * 0.3, -h * 0.6], [-w * 0.62, -h * 0.45]]);
for (r = [0, 180]) rotate(r) translate([0, -DEEP + 0.3, 0]) {
  material(WOOD) wave_board(THICK - 0.04, THICK + 0.27, -3.75, 3.75, 0.1);
  material(WOOD) translate([0, -0.06, 0]) wave_board(THICK - 0.04, THICK + 0.12, -3.75, 3.75, 0.1);
  translate([0, -0.06, wave(0) - THICK - 0.2]) red_drop(0.5, 0.33);
  material(BRASS) translate([0, -0.1, wave(0) - THICK - 0.13]) box([-0.5, 0, -0.08], [0.5, 0.06, 0.12]);
  for (s = [-1, 1]) {
    translate([s * 1.9, -0.06, wave(1.9) - THICK - 0.22]) rotate([0, s * 30, 0]) red_drop(0.5, 0.3);
    material(BRASS) translate([s * 1.45, -0.1, wave(1.45) - THICK - 0.1]) rotate([0, s * 26, 0]) cube([0.6, 0.06, 0.2], center = true);
    material(BRASS) translate([s * 3.45, -0.1, wave(3.45) - THICK - 0.1]) rotate([0, s * 13, 0]) cube([0.62, 0.06, 0.22], center = true);
    material(TIPS) translate([s * 3.8, -0.06, wave(3.8) - THICK - 0.12]) rotate([0, s * 18, 0]) cube([0.07, 0.16, 0.34], center = true);
  }
}
// Curved ribs and boards under the wave
material(WOOD) for (y = [-3.05, -2.5, 2.5, 3.05]) translate([0, y, 0]) wave_board(THICK + 0.08, THICK + 0.22, -2.9, 2.9, 0.09, 10);

// Two rows of rafters under the side eaves, with pale ends
for (s = [-1, 1], i = [0 : 10]) let (y = -3.4 + i * 6.8 / 10) {
  material(WOOD) { box([s > 0 ? 2.4 : -3.75, y - 0.045, 3.86], [s > 0 ? 3.75 : -2.4, y + 0.045, 3.955]); box([s > 0 ? 2.46 : -3.3, y - 0.05, 3.72], [s > 0 ? 3.3 : -2.46, y + 0.05, 3.83]); }
  material(BRASS) { translate([s * 3.762, y, 3.908]) cube([0.02, 0.095, 0.1], center = true); translate([s * 3.312, y, 3.775]) cube([0.02, 0.105, 0.115], center = true); }
}
material(WOOD) for (s = [-1, 1]) box([s * 2.35 - 0.04, -2.3, 3.716], [s * 2.35 + 0.04, 2.3, 4.56]);
material(WOOD) for (s = [-1, 1]) { box([s * 2.35 - 0.1, -2.9, 3.56], [s * 2.35 + 0.1, 2.9, 3.715]); box([s * 3.25 - 0.06, -3.4, 3.835], [s * 3.25 + 0.06, 3.4, 3.85]); }

// Posts on their stones: square at the corners, round in the middle
for (sx = [-1, 1]) {
  for (sy = [-1, 1]) translate([sx * POST[0], sy * POST[1], 0]) {
    material(WOOD) box([-0.15, -0.15, 0.3], [0.15, 0.15, 3.3]);
    material(CARVED) translate([0, 0, 0.2]) rotate(45) cylinder(r1 = 0.42, r2 = 0.25, h = 0.2, $fn = 4);
    brass([-0.165, -0.165, 0.38], [0.165, 0.165, 0.75]);
    brass([-0.165, -0.165, 2.95], [0.165, 0.165, 3.12]);
    brass([-0.19, -0.19, RAIL[0] - 0.01], [0.19, 0.19, RAIL[1] + 0.01]);
    // the carved head on each outer face, and the bracket over it
    material(CARVED) for (v = [[sx, 0], [0, sy]]) translate([v[0] * 0.36, v[1] * 0.36, 3.17]) scale([v[0] ? 1.2 : 0.8, v[1] ? 1.2 : 0.8, 0.9]) rotate(18) sphere(0.24, $fn = 5);
    bracket([sx > 0 ? 0 : 180, sy * 90, sx > 0 ? 180 : 0]);
  }
  translate([sx * POST[0], 0, 0]) {
    material(WOOD) cylinder(r = 0.2, h = 3.5, $fn = 12);
    material(CARVED) box([-0.45, -0.45, 0.2], [0.45, 0.45, 0.42]);
    material(BRASS) { translate([0, 0, 0.42]) cylinder(r = 0.235, h = 0.25, $fn = 12); translate([0, 0, 0.66]) cylinder(r1 = 0.225, r2 = 0.205, h = 0.28, $fn = 8); translate([0, 0, 2.72]) cylinder(r = 0.212, h = 0.5, $fn = 12); translate([0, 0, RAIL[0] - 0.01]) cylinder(r = 0.235, h = 0.25, $fn = 12); }
    // the pale scroll that stands out from the middle of each side
    translate([sx * 0.55, 0, 3.5]) rotate([90, 0, 0]) material(TIPS) linear_extrude(0.2, center = true) scale([sx, 1]) { difference() { circle(0.24, $fn = 12); translate([-0.05, 0.02]) circle(0.165, $fn = 9); } translate([-0.04, 0.02]) difference() { circle(0.1, $fn = 8); circle(0.05, $fn = 6); } translate([-0.5, -0.24]) square([0.5, 0.08]); }
    bracket([90, -90]);
  }
}
// Stacked blocks and arms with pale ends
module bracket(arms) translate([0, 0, 3.25]) {
  material(CARVED) { box([-0.2, -0.2, 0], [0.2, 0.2, 0.14]); translate([0, 0, 0.141]) linear_extrude(0.24) { square([0.838, 0.16], center = true); square([0.16, 0.838], center = true); } }
  for (a = arms) rotate(a) {
    material(TIPS) rotate([90, 0, 0]) linear_extrude(0.17, center = true) polygon([[0.421, 0.02], [0.5, 0.1], [0.46, 0.3], [0.58, 0.48], [0.5, 0.5], [0.421, 0.36]]);
  }
}

// Beams, and the carving between them
for (sx = [-1, 1]) translate([sx * POST[0], 0, 0]) {
  material(WOOD) { box([-0.1, -2.15, RAIL[0]], [0.1, 2.15, RAIL[1]]); box([-0.1, -1.9, BEAM[0]], [0.1, 1.9, BEAM[1]]); }
  for (sy = [-1, 1]) {
    brass([-0.115, sy * 2.15 - 0.03, RAIL[0] - 0.01], [0.115, sy * 2.15 + 0.03, RAIL[1] + 0.01]);
    brass([-0.11, sy * 1.55 - 0.16, BEAM[0] + 0.01], [0.11, sy * 1.55 + 0.16, BEAM[1] + 0.005]);
    translate([0, sy * 0.975, 0]) {
      material(WOOD) difference() { box([-0.07, -0.78, RAIL[1]], [0.07, 0.78, BEAM[0]]); box([-0.2, -0.64, RAIL[1] + 0.1], [0.2, 0.64, BEAM[0] - 0.1]); }
      translate([0, 0, RAIL[1] + 0.08]) rotate(90) carving(1.32, BEAM[0] - RAIL[1] - 0.16, 0.4, 0.1);
      translate([0, 0, BEAM[1]]) rotate(90) carving(1.3, 0.33, 0.65, 0.16);
    }
  }
}
for (sy = [-1, 1]) translate([0, sy * POST[1], 0]) {
  material(WOOD) { box([-2.19, -0.11, BEAM[0]], [2.19, 0.11, BEAM[1]]); box([-2.6, -0.1, 3.62], [2.6, 0.1, 3.86]); }
  for (x = [-1.95, 0, 1.95]) brass([x - (x ? 0.22 : 0.5), -0.125, BEAM[0] + 0.01], [x + (x ? 0.22 : 0.5), 0.125, BEAM[1] + 0.005]);
  for (x = [-1.9, 0, 1.9]) brass([x - 0.35, -0.115, 3.64], [x + 0.35, 0.115, 3.84]);
  for (s = [-1, 1]) translate([s * 1.15, 0, BEAM[1]]) carving(1.5, 0.37, 0.75, 0.16);
  bracket([0, 180, sy * 90]);
  // the carved boards under the wave
  material(CARVED) rotate([90, 0, 0]) linear_extrude(0.06, center = true) polygon(concat([[-2.6, 3.8]], [for (x = both(WAVE)) if (abs(x) < 2.65) [x, wave(x) - 0.45]], [[2.6, 3.8]]));
  translate([0, sy * 0.06, 3.88]) carving(3.2, 0.75, 0.8, 0.12);
}

// The doors, shut. Crests are carved on the south side and lions on the north
LEAF = 1.83;
module relief(points, t = 0.05) material(CARVED) rotate([90, 0, 0]) linear_extrude(t) polygon(points);
module crest() relief([[0, -0.25], [0.08, -0.05], [0.2, -0.16], [0.28, 0], [0.16, 0.05], [0.18, 0.18], [0.07, 0.08], [0, 0.28], [-0.07, 0.08], [-0.18, 0.18], [-0.16, 0.05], [-0.28, 0], [-0.2, -0.16], [-0.08, -0.05]]);
module lion() { relief([[-0.3, 0.2], [-0.2, 0.1], [0.05, 0.08], [0.1, 0.2], [0.22, 0.24], [0.31, 0.12], [0.27, 0], [0.18, -0.03], [0.24, -0.22], [0.15, -0.22], [0.08, -0.07], [-0.08, -0.07], [-0.12, -0.22], [-0.22, -0.22], [-0.2, -0.05], [-0.25, 0.05], [-0.36, 0.1]]); }
material(WOOD) {
  for (s = [-1, 1]) box([s * 1.97 - 0.13, -0.12, 0.2], [s * 1.97 + 0.13, 0.12, 3.1]);
  box([-2.3, -0.13, BEAM[0]], [2.3, 0.13, 3.3]);
  box([-2, -0.14, 0.1], [2, 0.14, 0.42]);
  box([-LEAF, -0.03, 0.4], [LEAF, 0.03, 2.3]);
}
material(CARVED) box([-2.3, -0.05, 3.3], [2.3, 0.05, 4.9]);
for (s = [-1, 1]) brass([s * 1.97 - 0.14, -0.13, 2.65], [s * 1.97 + 0.14, 0.13, 3.0]);
for (side = [0, 180], s = [-1, 1]) rotate(side) translate([s * LEAF / 2, 0, 0]) {
  w = LEAF - 0.02;
  material(WOOD) {
    for (x = [-w / 2 + 0.05, w / 2 - 0.05]) box([x - 0.05, -0.075, 0.42], [x + 0.05, 0.01, 3]);
    box([-0.09, -0.07, 0.42], [0.09, 0.01, 2.3]);
    for (z = [0.47, 1.32, 2.14, 2.32, 2.82, 2.97]) box([-w / 2, -0.07, z - 0.05], [w / 2, 0.01, z + 0.05]);
  }
  // thin strips of carving, brass crosses, and a panel in each space
  material(CARVED) { for (z = [0.6, 1.2, 1.44, 2.02], x = [-0.47, 0.47]) box([x - 0.32, -0.055, z - 0.035], [x + 0.32, 0, z + 0.035]); box([-0.03, -0.085, 0.65], [0.03, 0, 1.15]); box([-0.03, -0.085, 1.5], [0.03, 0, 1.97]); }
  for (z = [0.47, 1.32, 2.14], x = [0, side == 0 ? -s * (w / 2 - 0.05) : s * (w / 2 - 0.05)]) { if (x == 0) brass([x - 0.24, -0.09, z - 0.045], [x + 0.24, 0, z + 0.045]); brass([x - 0.045, -0.092, z - 0.2], [x + 0.045, 0, z + 0.2]); }
  for (z = [0.9, 1.73], x = [-0.46, 0.46]) translate([x, -0.05, z]) if (side == 0) crest(); else lion();
  if (side == 0) translate([0, 0, 2.37]) carving(w - 0.2, 0.42, 0.42, 0.06);
}

// The paved floor, with a stone edge and a step down to the railing; heights from laser points, the step from a photograph
material("york-stone") box([-3.35, -2.95, -0.3], [3.35, 2.95, 0.26]);
material("worn-grey-stone") { box([-3.6, -3.2, -0.3], [3.6, 3.2, 0.25]); box([-3.95, -3.55, -0.3], [3.95, 3.55, 0.12]); box([-4.4, -3.82, -0.3], [4.4, 3.82, 0.03]); }

// The wooden railing round it
module fence(a, b) stand(a, b) material(WOOD) {
  l = norm(b - a);
  n = round(l / 0.25);
  m = round(l / 2.2);
  box([-0.06, -0.06, FENCE_TOP - 0.06], [l - 0.061, 0.06, FENCE_TOP]);
  // two thin rails near the top and one at the foot, just clear of the uprights so that they stay light
  for (z = [0.1, 0.72, 0.86]) let (y = z < 0.2 ? 0 : -0.045) box([0.051, y, z - (z < 0.2 ? 0.05 : 0.018)], [l - 0.051, y + 0.014, z + 0.018]);
  for (i = [0 : n]) let (p = i % round(n / m) == 0 && i < n - 2) if (i < n) translate([i * l / n, 0, 0]) box(p ? [-0.05, -0.05, -0.3] : [-0.032, -0.03, 0.16], p ? [0.05, 0.05, FENCE_TOP - 0.061] : [0.032, 0.03, FENCE_TOP - 0.061]);
}
fence([-FENCE[0], -FENCE[1]], [FENCE[0], -FENCE[1]]);
fence([FENCE[0], -FENCE[1]], [FENCE[0], FENCE[1]]);
fence([FENCE[0], FENCE[1]], [-FENCE[0], FENCE[1]]);
fence([-FENCE[0], FENCE[1]], [-FENCE[0], -FENCE[1]]);
