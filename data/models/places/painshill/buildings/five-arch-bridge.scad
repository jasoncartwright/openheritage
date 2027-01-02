use <openheritage-1.scad>

// The Five Arch Bridge, rebuilt in white concrete with stone copings. x runs along it, towards the south.
// Zero is the path at its north end, 17.7 m above the sea. The lake is 1.2 m lower.
// The line, the width, the deck and the parapets are from the laser survey of 2023. The arches and panels are from photographs.
WATER = -1.2;
FOOT = WATER - 1.4;
BREAKS = [-11.1, -6.9, -2.5, 2.5, 6.9, 11.1];   // the parapet bends or has a pedestal at each
OUT = 2.17;                // half the width over the walls
IN = 1.7;                  // half the width of the path
TOP = 1.5;                 // the coping in the middle
FALL = 0.121;              // how steeply the parapets go down on each side
DECK = 0.72;
DECK_FALL = 0.077;
PANEL = 0.9;               // from the coping to the line below the panels
// Middle, half the width at the water, and height above the water. Each is part of a circle.
ARCHES = [[-9, 1.63, 0.76], [-4.7, 1.87, 1.3], [0, 2.08, 1.57], [4.7, 1.87, 1.3], [9, 1.63, 0.76]];
WHITE = "white-render";

function slope(x, top, fall) = top - fall * max(0, abs(x) - 2.5);
function coping(x) = slope(x, TOP, FALL);
function deck(x) = slope(x, DECK, DECK_FALL);

module both() for (t = [0, 180]) rotate(t) children();
// A strip in the face of the bridge that is `low` to `high` under the coping.
module strip(from, to, low, high) let (xs = concat([from], [for (b = BREAKS) if (b > from && b < to) b], [to]))
  polygon([for (x = xs) [x, coping(x) - low], for (i = [len(xs) - 1 : -1 : 0]) [xs[i], coping(xs[i]) - high]]);
// On the face that looks towards minus y
module face(depth, proud) translate([0, -OUT, 0]) slab(depth, proud) children();

module hole(a) let (r = (a[1] * a[1] + a[2] * a[2]) / (2 * a[2])) intersection() {
  translate([a[0], WATER + a[2] - r]) circle(r, $fn = 72);
  translate([a[0] - a[1] - 0.06, FOOT - 1]) square([2 * a[1] + 0.12, 9]);
  translate([a[0] - r, WATER - 0.25]) square([2 * r, 9]);
}
module holes() for (a = ARCHES) { hole(a); translate([a[0] - a[1] - 0.06, FOOT - 1]) square([2 * a[1] + 0.12, WATER - 0.2 - FOOT + 1]); }

DARK = "grey-sandstone";     // the copings, which have turned grey, and the joints
FIELD = "portland-stone";        // inside the panels
CORE = 0.05;                     // how deep the panels and the joints are

// The plain body. It lines the arches, and shows in the joints.
material("concrete") translate([0, CORE - OUT, 0]) slab(2 * (OUT - CORE)) difference() {
  polygon([[-11.1, FOOT], [11.1, FOOT], for (x = [11.1, 2.5, -2.5, -11.1]) [x, min(coping(x) - PANEL + 0.05, deck(x) - 0.05)]]);
  holes();
}
// The face of the wall. Its blocks are too finely jointed to see from far off, so only the joints over the piers are drawn.
module wall() difference() {
  polygon([[-11.1, WATER - 0.3], [11.1, WATER - 0.3], for (x = [11.1, 2.5, -2.5, -11.1]) [x, coping(x) - PANEL]]);
  holes();
  for (x = BREAKS) translate([x - 0.025, FOOT]) square([0.05, 9]);
}

// Each bay has a small, a long and a small panel: [from, to]
SMALL = 0.27;
function start(i) = BREAKS[i] + (i == 0 ? 0.57 : 0.24);
function end(i) = BREAKS[i + 1] - (i == 4 ? 0.57 : 0.24);
function split(i) = let (a = start(i), b = end(i), s = (b - a) * SMALL) [a, a + s, b - s, b];
// Its corners are cut out in curves
module panel(from, to) let (m = 0.15, low = 0.24, high = 0.77) difference() {
  strip(from + m, to - m, low, high);
  for (x = [from + m, to - m], d = [low, high]) translate([x, coping(x) - d]) circle(0.1, $fn = 12);
}
module panels() for (i = [0 : 4], k = [0 : 2]) panel(split(i)[k], split(i)[k + 1]);

both() {
  material(FIELD) face(0.12, -CORE) strip(-11.05, 11.05, 0.1, PANEL);
  material(WHITE) {
    translate([0, CORE + 0.06, 0]) face(OUT - IN - CORE - 0.06, 0) strip(-11.1, 11.1, 0.1, PANEL);
    // The front of the parapet, with the panels and the joints between them sunk into it
    face(CORE + 0.01, 0.03) difference() {
      strip(-11.1, 11.1, 0.1, PANEL);
      panels();
      for (i = [0 : 4], x = [split(i)[1], split(i)[2]]) strip(x - 0.02, x + 0.02, 0, 1);
    }
    face(CORE + 0.01, 0) wall();
    // The pedestals show on both faces
    for (x = BREAKS) let (e = abs(x) > 11 ? 0.3 : 0.22, c = abs(x) > 11 ? x - sign(x) * 0.27 : x) face(OUT - IN + 0.07, 0.06) strip(c - e, c + e, 0.08, PANEL);
    // Inside, a kerb along the path and flat strips between the plain panels
    translate([0, -IN - 0.02, 0]) slab(0.12) polygon([for (x = [-11.1, -2.5, 2.5, 11.1]) [x, deck(x) - 0.1], for (x = [11.1, 2.5, -2.5, -11.1]) [x, deck(x) + 0.15]]);
    for (i = [0 : 4], x = [split(i)[1], split(i)[2]]) face(OUT - IN + 0.025, 0) strip(x - 0.1, x + 0.1, 0.1, PANEL);
  }
  // Stone copings, a little higher and wider on the pedestals, and the thin moulding under the panels
  material(DARK) {
    face(OUT - IN + 0.06, 0.1) strip(-11.1, 11.1, 0, 0.12);
    for (x = BREAKS) let (e = abs(x) > 11 ? 0.36 : 0.3, c = abs(x) > 11 ? x - sign(x) * 0.27 : x) face(OUT - IN + 0.14, 0.14) strip(c - e, c + e, -0.05, 0.12);
    face(0.1, 0.07) strip(-11.1, 11.1, PANEL - 0.02, PANEL + 0.04);
  }
  // A low curved wall leads away from each end
  for (end = [-1, 1]) scale([end, 1, 1]) translate([11.05, -OUT - 0.72, 0]) {
    material(WHITE) translate([0, 0, FOOT + 1]) linear_extrude(coping(11.1) - 0.38 - FOOT - 1) wing(0.72, 1);
    material(DARK) translate([0, 0, coping(11.1) - 0.4]) linear_extrude(0.1) wing(0.66, 1.06);
  }
}
module wing(r1, r2) intersection() { difference() { circle(r2, $fn = 40); circle(r1, $fn = 40); } square(3); }

// The gravel path
material("gravel") rotate([90, 0, 0]) translate([0, 0, -IN - 0.02]) linear_extrude(2 * IN + 0.04)
  polygon([for (x = [-11.1, -2.5, 2.5, 11.1]) [x, deck(x)], for (x = [11.1, 2.5, -2.5, -11.1]) [x, deck(x) - 0.15]]);
// A path of points [x, z] on the bank, which ends just under the ground, and the turf that slopes down beside it
module ramp(points, half, deep = 0.15) for (i = [0 : len(points) - 2]) hull() for (p = [points[i], points[i + 1]]) let (w = p[2] == undef ? half : p[2])
  translate([p[0], 0, p[1]]) box([-0.005, -w, -deep], [0.005, w, 0]);
// The turf comes out as far as the third number of each point
module shoulder(points, half, drop) for (i = [0 : len(points) - 2]) hull() for (p = [points[i], points[i + 1]]) translate([p[0], 0, p[1]]) {
  box([-0.005, -half, -0.1], [0.005, half, -0.05]);
  box([-0.005, -half - p[2], -drop - 0.5], [0.005, half + p[2], -drop]);
}
NORTH = [[-11.05, 0.06, 1.7], [-12.5, 0.1, 1.68], [-13.4, 0.09, 1.6], [-14.3, 0.02, 1.45]];
SOUTH = [[11.05, 0.06, 1.7], [12, 0, 1.7], [13, -0.05, 1.68], [14, -0.12, 1.65], [15.2, -0.24, 1.55], [16, -0.42, 1.45]];
material("gravel") { ramp(NORTH, IN); ramp(SOUTH, IN); }
material("rough-turf") {
  shoulder([[-11.2, 0.07, 0.1], [-12.1, 0.09, 0.2], [-12.2, 0.09, 1], [-13.2, 0.09, 1]], 1.75, 0.5);
  shoulder([[11.2, 0.05, 0.1], [12.1, 0, 0.2], [12.2, -0.01, 1], [14.2, -0.13, 1]], 1.75, 0.55);
}
