use <openheritage-1.scad>

// An oval tent of painted fibreglass over a white inner wall. Its two ovals, the fall of its cloth and the dome are from the
// laser survey of 2023, and everything else from photographs of 2007 to 2025. x points out of the opening, towards the lake.
CORNICE = [2.4, 2.98];   // from the middle to the cornice, along x and y (laser)
FOOT = [5.35, 6.1];      // and to the foot of the cloth (laser)
GRAVEL = 0.16;           // the map's ground rises this far under the tent
LEDGE = 3.05;            // top of the cornice (laser)
CLOTH = "white-paint";
BLUE = "deep-blue-paint";
FRINGE = "deep-blue-paint";
GOLD = "gold-leaf";
WALL = "white-render";
OPEN = 40;               // the opening reaches this far to each side

function oval(size, a) = [size[0] * cos(a), size[1] * sin(a)];
function lerp(a, b, t) = a + (b - a) * t;

// A sheet through rows of points, `thick` deep towards `back`. All rows are the same length.
module sheet(rows, back) {
  m = len(rows); n = len(rows[0]);
  points = concat([for (r = rows) for (p = r) p], [for (r = rows) for (p = r) p + back(p)]);
  function q(i, j, s) = s * m * n + i * n + j;
  polyhedron(points, concat(
    [for (i = [0 : m - 2], j = [0 : n - 2], h = [0, 1]) h ? [q(i, j, 0), q(i + 1, j, 0), q(i + 1, j + 1, 0)] : [q(i, j, 0), q(i + 1, j + 1, 0), q(i, j + 1, 0)]],
    [for (i = [0 : m - 2], j = [0 : n - 2], h = [0, 1]) h ? [q(i, j, 1), q(i + 1, j + 1, 1), q(i + 1, j, 1)] : [q(i, j, 1), q(i, j + 1, 1), q(i + 1, j + 1, 1)]],
    [for (i = [0 : m - 2], h = [0, 1]) h ? [q(i, 0, 0), q(i, 0, 1), q(i + 1, 0, 1)] : [q(i, 0, 0), q(i + 1, 0, 1), q(i + 1, 0, 0)]],
    [for (i = [0 : m - 2], h = [0, 1]) h ? [q(i, n - 1, 0), q(i + 1, n - 1, 0), q(i + 1, n - 1, 1)] : [q(i, n - 1, 0), q(i + 1, n - 1, 1), q(i, n - 1, 1)]],
    [for (j = [0 : n - 2], h = [0, 1]) h ? [q(0, j, 0), q(0, j + 1, 0), q(0, j + 1, 1)] : [q(0, j, 0), q(0, j + 1, 1), q(0, j, 1)]],
    [for (j = [0 : n - 2], h = [0, 1]) h ? [q(m - 1, j, 0), q(m - 1, j, 1), q(m - 1, j + 1, 1)] : [q(m - 1, j, 0), q(m - 1, j + 1, 1), q(m - 1, j + 1, 0)]]));
}

// How the cloth falls from the cornice to the pegs: [how far out, from 0 to 1, height] (laser).
FALL = [[0, 2.86], [0.02, 2.6], [0.05, 2.3], [0.08, 2.08], [0.12, 1.88], [0.16, 1.74], [0.2, 1.61], [0.25, 1.48], [0.36, 1.2], [0.5, 0.88], [0.7, 0.52], [1, 0.2]];
// The edge beside the opening, which hangs in a swag, is tied back at a rosette and runs down to the last peg.
EDGE = [[1.86, 1.9, 2.86], [1.95, 1.9, 2.55], [2.05, 1.92, 2.28], [2.18, 1.98, 2.03], [2.33, 2.1, 1.84], [2.5, 2.27, 1.74], [2.66, 2.46, 1.72], [2.8, 2.62, 1.6], [3, 2.64, 1.25], [3.36, 2.7, 0.8], [3.8, 2.8, 0.42], [4.3, 2.98, 0.19]];
LAST = len(EDGE) - 1;
TIED = [2.72, 2.56, 1.74];
// The pegs, and between them the foot of the cloth curves in and up a little.
PEGS = [46, 67.5, 90, 112.5, 135, 157.5, 180];
ANGLES = concat([OPEN, 43], [for (i = [0 : 5], k = [0 : 2]) lerp(PEGS[i], PEGS[i + 1], k / 3)], [180]);
function between(a) = a < 46 ? 0 : let (t = (a - 90) / 22.5, f = t - floor(t)) 4 * f * (1 - f);
// The ground is a little higher at the back.
function rise(a) = 0.05 * max(0, -cos(a));
function cloth(a, i) = let (
  t = FALL[i][0], slack = between(a) * pow(t, 3),
  p = lerp(oval(CORNICE, a), oval(FOOT, a), t - 0.045 * slack), z = FALL[i][1] + 0.05 * slack + rise(a) * t * t,
  first = lerp(oval(CORNICE, OPEN), oval(FOOT, OPEN), t), w = pow(max(0, 1 - (a - OPEN) / 42), 1.6),
  // Soft folds near the edge, gathered at the rosette.
  fold = (a > OPEN && a < 62) ? 0.05 * sin((a - OPEN) * 60) * sin(t * 180) : 0)
  [p[0] + w * (EDGE[i][0] - first[0]) + fold, p[1] + w * (EDGE[i][1] - first[1]), z + w * (EDGE[i][2] - FALL[i][1])];
inwards = function (p) let (d = norm([p[0], p[1]])) [-0.03 * p[0] / d, -0.03 * p[1] / d, -0.035];

module side() {
  material(CLOTH) sheet([for (i = [0 : LAST]) [for (a = ANGLES) cloth(a, i)]], inwards);
  // A thick fold of cloth runs beside the edge.
  material(CLOTH) for (i = [0 : LAST - 1]) hull() for (q = [i, i + 1]) translate(EDGE[q] + [-0.03, 0.13, 0.03]) sphere(r = q == 0 || q == LAST ? 0.05 : 0.1, $fn = 7);
  // The fringe along the edge.
  material(FRINGE) sheet([for (i = [0 : LAST]) [EDGE[i] + [0.02, 0.03, 0.015], EDGE[i] + (i < 7 ? [0.02, -0.06, i == 0 ? -0.02 : -0.13] : [0.02, -0.13, i == LAST ? -0.03 : -0.09])]], function (p) [-0.035, 0, -0.01]);
  material("cream-paint") translate(TIED) rotate([0, 78, 35]) { cylinder(r1 = 0.15, r2 = 0.1, h = 0.09, $fn = 9); for (a = [0 : 60 : 300]) rotate(a) translate([0.09, 0, 0.05]) sphere(r = 0.055, $fn = 6); sphere(r = 0.11, $fn = 8); }
  material(CLOTH) { bar([2.78, 2, -0.3], [2.62, 2.48, 1.68], 0.055); bar([2.67, 2.3, 1.62], [2.62, 2.52, 1.64], 0.05); }
  // Turned blue pegs hold the foot.
  for (a = concat([40, 46], [for (i = [1 : 6]) PEGS[i]])) translate(concat(a == 40 ? [4.46, 3.12] : oval(FOOT + [0.1, 0.1], a == 46 ? 42.5 : a), GRAVEL - 0.04 + rise(a) / 2)) peg();
}
module peg() material(BLUE) {
  cylinder(r = 0.03, h = 0.3, center = true, $fn = 6);
  turned([[0, 0.08], [0.06, 0.1], [0.105, 0.18], [0.1, 0.24], [0.04, 0.3], [0.05, 0.34], [0.02, 0.38], [0.03, 0.42], [0, 0.52]], 10);
}
side();
mirror([0, 1, 0]) side();

// Four swags across the opening, each with a fringe, and a tassel between each two.
HANG = [-OPEN, -19.5, 0, 19.5, OPEN];
module swag(a, b) {
  function low(s, d) = let (k = lerp(a, b, s), p = oval(CORNICE + [0.02, 0.02] + [1, 1] * 0.07 * sin(s * 180) * d, k)) [p[0], p[1], 2.88 - (0.16 + 0.36 * pow(sin(s * 180), 0.8)) * d];
  steps = [0 : 1 / 8 : 1];
  material(CLOTH) sheet([for (d = [0, 0.3, 0.45, 0.65, 0.78, 1]) [for (s = steps) low(s, d) + ((d == 0.45 || d == 0.78) ? [-0.045 * sin(s * 180), 0, 0] : [0, 0, 0])]], function (p) [-0.05, 0, 0]);
  material(FRINGE) sheet([for (d = [-0.02, 0.15]) [for (s = steps) low(s, 1) - [0, 0, d] + [0.012, 0, 0]]], function (p) [-0.04, 0, 0]);
}
for (i = [0 : 3]) swag(HANG[i], HANG[i + 1]);
material(FRINGE) for (a = HANG) translate(concat(oval(CORNICE + [0.05, 0.05], a), 2.43)) { translate([0, 0, 0.17]) sphere(r = 0.045, $fn = 8); cylinder(r1 = 0.07, r2 = 0.035, h = 0.15, $fn = 8); translate([0, 0, 0.1]) cylinder(r = 0.012, h = 0.35, $fn = 5); }

// The cornice, with pierced leaves above and below it.
module ring(out, in, low, high) translate([0, 0, low]) linear_extrude(high - low) difference() { scale(CORNICE + [out, out]) circle(r = 1, $fn = 60); scale(CORNICE - [in, in]) circle(r = 1, $fn = 60); }
LEAVES = 44;
module leaf(up) { polygon([[-0.2, -0.02], [0.2, -0.02], [0.19, 0.06], [0.13, 0.1], [0.11, 0.07], [0.07, 0.1], [0.06, 0.15], [0, up], [-0.06, 0.15], [-0.07, 0.1], [-0.11, 0.07], [-0.13, 0.1], [-0.19, 0.06]]); }
module round(size, count, from = 0) for (i = [0 : count - 1]) let (a = from + i * 360 / count, p = oval(size, a)) translate(concat(p, 0)) rotate(atan2(size[0] * sin(a), size[1] * cos(a))) rotate([90, 0, 90]) children();
material(BLUE) {
  ring(0.08, 0.12, LEDGE - 0.13, LEDGE);
  ring(0.13, 0.12, LEDGE - 0.1, LEDGE - 0.03);
  round(CORNICE + [0.04, 0.04], LEAVES) translate([0, LEDGE, 0]) linear_extrude(0.035) leaf(0.23);
  round(CORNICE + [0.05, 0.05], LEAVES) translate([0, LEDGE - 0.12, 0]) mirror([0, 1]) linear_extrude(0.035) leaf(0.2);
  // Twelve holders for plumes, which lean out.
  for (a = [8 : 30 : 338]) translate(concat(oval(CORNICE - [0.08, 0.08], a), LEDGE - 0.02)) rotate(a) rotate([0, 6, 0]) { cylinder(r1 = 0.045, r2 = 0.105, h = 0.62, $fn = 10); translate([0, 0, 0.6]) cylinder(r1 = 0.105, r2 = 0.125, h = 0.05, $fn = 10); }
}
// The flat ledge behind the cornice, and the ceiling under it.
material(CLOTH) translate([0, 0, LEDGE - 0.12]) scale([CORNICE[0] - 0.05, CORNICE[1] - 0.05, 1]) cylinder(r = 1, h = 0.1, $fn = 40);

// The dome (laser), white below and blue above, with ten ribs of leaves.
DOME = [[2.1, 3], [2, 3.14], [1.8, 3.28], [1.58, 3.44], [1.3, 3.7], [1.02, 4.1], [0.76, 4.36], [0.48, 4.58], [0.28, 4.76], [0.2, 4.95]];
WIDE = [0.9, 1];
BAND = 5;
module dome_part(from, to) scale([WIDE[0], WIDE[1], 1]) rotate(18) turned(concat([[0, DOME[from][1]]], [for (i = [from : to]) DOME[i]], [[0, DOME[to][1]]]), 40);
function on_dome(a, r, z) = [WIDE[0] * r * cos(a), WIDE[1] * r * sin(a), z];
material(CLOTH) dome_part(0, BAND);
material(BLUE) dome_part(BAND, 9);
material(BLUE) {
  for (a = [18 : 36 : 342]) {
    for (i = [1 : 8]) hull() for (k = [i, i + 1]) translate(on_dome(a, DOME[k][0] + 0.005, DOME[k][1])) sphere(r = 0.032, $fn = 5);
    for (i = [1 : BAND - 1], f = [0, 0.5]) let (r = lerp(DOME[i][0], DOME[i + 1][0], f), z = lerp(DOME[i][1], DOME[i + 1][1], f)) translate(on_dome(a, r, z)) rotate(a) rotate([0, 48, 0]) scale([0.5, 1, 0.3]) sphere(r = 0.12, $fn = 6);
  }
  // Leaves where the blue begins.
  for (i = [0 : 29]) translate(on_dome(i * 12 + 6, DOME[BAND][0] + 0.01, DOME[BAND][1] - 0.01)) rotate(i * 12 + 6) rotate([0, 42, 0]) scale([i % 3 == 1 ? 1.3 : 0.9, 1.1, 0.3]) sphere(r = 0.11, $fn = 6);
}

// The gilded finial: curling leaves, a tall spike and a crescent, with a small blue flag.
material(GOLD) translate([0, 0, 4.92]) {
  turned([[0.2, 0], [0.25, 0.04], [0.2, 0.09], [0.14, 0.1], [0.12, 0.2], [0.14, 0.38], [0.15, 0.44], [0.11, 0.5], [0.115, 0.56], [0.03, 1.1], [0.025, 1.34]], 14);
  for (a = [0 : 60 : 300]) rotate(a + 30) let (c = [[0.16, 0.06], [0.27, 0.13], [0.33, 0.24], [0.4, 0.33], [0.46, 0.33], [0.48, 0.27]]) for (k = [0 : 4]) hull() for (q = [k, k + 1]) translate([c[q][0], 0, c[q][1]]) scale([1, 1.5, 1]) sphere(r = 0.045 - 0.004 * q, $fn = 7);
  translate([0, 0, 1.5]) rotate([90, 0, 90]) linear_extrude(0.06, center = true) difference() { circle(r = 0.21, $fn = 28); translate([0, 0.085]) circle(r = 0.172, $fn = 28); }
}
material(BLUE) translate([0, 0, 6.18]) rotate([90, 0, 90]) linear_extrude(0.02, center = true) polygon([[0, -0.1], [0, 0.08], [-0.3, 0.1], [-0.55, 0.05], [-0.8, 0.12], [-0.68, 0.02], [-0.8, -0.08], [-0.55, -0.12], [-0.3, -0.06]]);

// The white wall inside: a curved back, two ends that stand forward, and a wing behind each curtain.
material(WALL) {
  translate([0, 0, -0.5]) linear_extrude(LEDGE + 0.4) intersection() {
    difference() { translate([0.9, 0]) scale([1.78, 2.5]) circle(r = 1, $fn = 40); translate([0.9, 0]) scale([1.55, 2.25]) circle(r = 1, $fn = 40); }
    translate([-3, -4]) square([4.3, 8]);
  }
  for (s = [-1, 1]) {
    box([1.15, min(s * 1.84, s * 2.14), -0.5], [1.62, max(s * 1.84, s * 2.14), LEDGE - 0.22]);
    for (w = [[[1.45, 2.1, 2.3], [1.5, 2.7, 1.6]], [[1.5, 2.7, 1.55], [1.85, 3.9, 0.75]]]) hull() for (p = w) translate([p[0], s * p[1], -0.5]) box([-0.08, -0.05, 0], [0.08, 0.05, p[2] + 0.5]);
  }
}
// A floor of gravel, with bricks inside the wall, and an oval of pale stone set in the path.
material("buff-gravel") translate([0, 0, GRAVEL - 0.5]) {
  for (q = [[0, 5.9, 6.65], [3.6, 3.4, 5.2]]) translate([q[0], 0, 0]) scale([q[1], q[2], 1]) { cylinder(r = 1.06, h = 0.36, $fn = 48); translate([0, 0, 0.35]) cylinder(r1 = 1.06, r2 = 1, h = 0.15, $fn = 48); }
}
material("brick") intersection() { translate([0.9, 0, 0]) scale([1.15, 2, 1]) cylinder(r = 1, h = GRAVEL + 0.03, $fn = 40); box([1, -1.84, 0], [3, 1.84, 1]); }
material("brick") intersection() { translate([0.9, 0, 0]) scale([1.6, 2.3, 1]) cylinder(r = 1, h = GRAVEL + 0.03, $fn = 40); box([-2, -2.4, 0], [1.01, 2.4, 1]); }
material("portland-stone") translate([4.45, 0.75, 0]) scale([0.62, 0.66, 1]) cylinder(r = 1, h = GRAVEL + 0.025, $fn = 28);
// The timber edging round the back.
material("timber") translate([0, 0, -0.3]) linear_extrude(GRAVEL + 0.34) intersection() { difference() { scale([5.98, 6.72]) circle(r = 1, $fn = 32); scale([5.92, 6.66]) circle(r = 1, $fn = 32); } translate([-7, -7]) square([8, 14]); }

// The long bench against the back wall, as it was in 2012 and 2018. In 2007 there was a shorter one.
material("fresh-white-paint") translate([0.05, -0.1, GRAVEL + 0.03]) {
  for (i = [0 : 3]) box([-0.2 + i * 0.12, -1.35, 0.42], [-0.1 + i * 0.12, 1.35, 0.46]);
  for (y = [-1.35, -0.45, 0.37, 1.27]) { box([0.18, y, 0], [0.26, y + 0.08, abs(y + 0.04) > 1 ? 0.66 : 0.42]); box([-0.24, y, 0], [-0.16, y + 0.08, 0.92]); }
  for (y = [-1.36, 1.26]) box([-0.22, y, 0.64], [0.3, y + 0.1, 0.69]);
  for (z = [0.52, 0.86]) box([-0.23, -1.35, z], [-0.17, 1.35, z + 0.07]);
  for (i = [0 : 17]) box([-0.215, -1.25 + i * 0.146, 0.55], [-0.185, -1.18 + i * 0.146, 0.9]);
}
