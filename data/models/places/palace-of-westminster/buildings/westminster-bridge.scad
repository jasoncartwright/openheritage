// Westminster Bridge, from Westminster (-x) to Lambeth (+x). y is 0 halfway between its two faces.
// Heights are in metres above sea level, and the whole is lowered by ZERO at the end.
use <openheritage-1.scad>

ZERO = 3.25;
// From the laser survey of 2018 and 2020
PIERS = [-122.9, -91.1, -56, -18.1, 21.6, 60.1, 94.9, 126.7];  // the lamps stand on the middle of each pier, and on the two banks
ENDS = [-127, 130.5];
function road(x) = 10.57 + 0.000585 * x - 0.0001425 * x * x + 2.06e-9 * x * x * x * x;  // within 3 cm of the survey
RAIL = 0.95;  // from the road to the top of the parapet
KERBS = [-8.6, 7.5];
POSTS = 1.8;  // between the black posts on the kerbs
LEDGE = 6.6;  // the ledge round each pier
SLOPE = [4.35, 5.05];  // the sloping stone at the foot of each pier

// From photographs, scaled by what the survey measured
FACE = 13.35;  // from the middle to the outside of the ironwork
SPRING = 4.1;  // where the arches start
GAP = 1.65;  // from the middle of a pier to the start of an arch
CROWN = 1.25;  // from the road down to the top of the opening
LEAF = 0.5;  // between the three-lobed holes in the parapet
BADGE = 3;  // a gilded badge under every third hole. The real ones are closer together
RIBS = [-10.8 : 2.7 : 10.8];  // the number is a guess
IRON = "pale-sage-paint";
GRANITE = "pale-granite";
STEPS = 18;
RIB = [4, 5, 7, 9, 11, 13, 14];  // the steps that a rib follows, above the smooth plates

function middle(i) = (PIERS[i] + PIERS[i + 1]) / 2;
function half(i) = (PIERS[i + 1] - PIERS[i]) / 2;
function across(i, k) = -cos(180 * k / STEPS);  // closer together near the piers, where the curve is steep
// The opening, and the top edge of the plain ring round it, both part of an ellipse
function under(i, x) = let (u = (x - middle(i)) / (half(i) - GAP)) SPRING + (road(middle(i)) - CROWN - SPRING) * sqrt(max(0, 1 - u * u));
function over(i, x) = let (u = (x - middle(i)) / (half(i) - 0.4)) 4.95 + (road(middle(i)) - 0.2 - 4.95) * sqrt(max(0, 1 - u * u));
function opening_line(i, up = 0) = [for (k = [0 : STEPS]) let (x = middle(i) + across(i, k) * (half(i) - GAP)) [x, under(i, x) + up]];

// A drawing of [along, height], from one place across the bridge to another
module sheet(y) translate([0, y[1], 0]) rotate([90, 0, 0]) linear_extrude(y[1] - y[0]) children();
module both() for (s = [0, 1]) mirror([0, s, 0]) children();
// A band that follows the road, between two heights above it
function along(x, step = 20) = let (n = ceil((x[1] - x[0]) / step)) [for (k = [0 : n]) x[0] + (x[1] - x[0]) * k / n];
function strip(x, z) = let (a = along(x)) concat([for (v = a) [v, road(v) + z[0]]], [for (k = [len(a) - 1 : -1 : 0]) [a[k], road(a[k]) + z[1]]]);
module band(x, y, z) sheet(y) polygon(strip(x, z));
// A moulding along the road, from its section as [out from the face, height above the road]
module moulding(x, section) for (k = [0 : len(along(x)) - 2]) let (a = along(x)[k], b = along(x)[k + 1])
  hull() for (v = [a, b - 0.001]) translate([v, FACE, road(v)]) rotate([90, 0, 90]) linear_extrude(0.001) polygon(section);

// An opening with this many lobes, the first pointing to `turn`. `cusp` is how near the points between them come to the middle
function lobes(r, count, turn, cusp, wide) = [for (l = [0 : count - 1]) let (a = turn + l * 360 / count, c = a + 180 / count)
  each [r * [cos(a - wide), sin(a - wide)], r * [cos(a + wide), sin(a + wide)], r * cusp * [cos(c), sin(c)]]];

module parapet(a, b) {
  n = floor((b - a - 0.3) / LEAF);
  first = (a + b) / 2 - (n - 1) * LEAF / 2;
  holes = [for (k = [0 : n - 1]) let (x = first + k * LEAF) [for (p = lobes(0.25, 3, 90, 0.45, 32)) p + [x, road(x) + 0.4]]];
  edge = strip([a, b], [0.1, 0.75]);
  points = concat(edge, [for (h = holes) each h]);
  material(IRON) {
    sheet([FACE - 0.2, FACE - 0.02]) polygon(points, concat([[for (k = [0 : len(edge) - 1]) k]],
      [for (h = [0 : n - 1]) [for (k = [0 : 8]) len(edge) + h * 9 + k]]));
    moulding([a, b], [[-0.3, 0.68], [0.06, 0.68], [0.1, 0.8], [0, RAIL], [-0.24, RAIL], [-0.34, 0.8]]);  // the rail
    moulding([a, b], [[-0.3, -0.16], [0.24, -0.16], [0.24, -0.08], [0.02, 0.16], [-0.3, 0.16]]);  // the ledge under it
  }
  // Small gilded badges in the shadow of the ledge
  material("gold-leaf") for (k = [0 : BADGE : n - 1]) let (x = first + k * LEAF)
    translate([x - 0.07, FACE - 0.02, road(x) - 0.33]) cube([0.14, 0.05, 0.15]);
}

module ring(r, wide, count, turn = 0) difference() { circle(r, $fn = 12); polygon(lobes(r - wide, count, turn, 0.55, count == 3 ? 30 : 32)); }

// The corner between an arch and a pier. `s` is 1 on the left of a span, and -1 on its right
module corner(i, s) {
  edge = s > 0 ? PIERS[i] : PIERS[i + 1];
  function at(d) = edge + s * d;
  function top(d) = road(at(d)) - 0.86;
  function foot(d) = over(i, at(d));
  // Each ring touches the bar at the top and the arch below
  function size(d, k = 0, r = 0.3) = k > 7 ? r : size(d, k + 1, (top(d) - min(foot(d + r * 0.75) + r * 0.25, foot(d + r * 0.3) + r * 0.55)) / 2);
  big = 2.35; next = 3.62;
  sheet([FACE - 0.24, FACE - 0.08]) {
    for (d = [big, next]) let (r = min(size(d), d == big ? 0.72 : 0.5))
      translate([at(d), top(d) - r + 0.03]) ring(r + 0.03, 0.07, 4, d == big ? 45 : 0);
    translate([at(1.9), foot(1.9) + 0.42]) ring(0.33, 0.08, 3, 90);
  }
}
// The plate behind a corner, in a darker green because it lies in shadow. The smooth ring hides its lower edge
module plate(i, s) {
  edge = s > 0 ? PIERS[i] : PIERS[i + 1];
  function at(d) = edge + s * d;
  function top(d) = road(at(d)) - 0.86;
  material("grey-green-bronze") sheet([FACE - 0.42, FACE - 0.3]) polygon(concat([for (d = [1.3, 2.4, 4.6, 9.1]) [at(d), min(over(i, at(d)), road(at(d)) - 0.85) - 0.12]],
    [[at(9.1), top(9.1) + 0.1], [at(1.3), top(1.3) + 0.1]]));
}
// The dark hole in the middle of a ring
module hole(i, s) {
  x = (s > 0 ? PIERS[i] : PIERS[i + 1]) + s * 3.62;
  r = min(0.5, (road(x) - 0.86 - over(i, x)) / 2 - 0.05);
  material("black-iron") translate([x, FACE - 0.28, road(x) - 0.83 - r]) cube([1.3 * r, 0.06, 1.3 * r], center = true);
}
module shield(x, z) {
  outline = [[-0.36, 0.42], [0, 0.5], [0.36, 0.42], [0.4, 0], [0.3, -0.34], [0, -0.52], [-0.3, -0.34], [-0.4, 0]];
  translate([x, 0, z]) {
    material("white-paint") sheet([FACE - 0.1, FACE + 0.02]) polygon(outline);
    for (q = [[0, 0, "red-paint"], [-1, 0, "gold-paint"], [0, -1, "deep-blue-paint"], [-1, -1, "red-paint"]])
      material(q[2]) sheet([FACE - 0.05, FACE + 0.04]) intersection() { polygon(outline * 0.85); translate([q[0] * 0.5, q[1] * 0.5]) square(0.5); }
  }
}

module span(i) {
  a = PIERS[i]; b = PIERS[i + 1];
  line = opening_line(i);
  // The plain outer face: everything from the opening to the ledge, less the two corners
  material(IRON) both() {
    sheet([FACE - 0.3, FACE]) difference() {
      polygon(concat([[a + 0.5, SPRING]], line, [[b - 0.5, SPRING]],
        [for (v = [for (k = [8 : -1 : 0]) a + 0.5 + (b - a - 1) * k / 8]) [v, road(v) - 0.38]]));
      for (s = [1, -1]) polygon([for (k = [0 : 12]) let (x = (s > 0 ? a : b) + s * (1.45 + 7.6 * k / 12)) [x, min(over(i, x), road(x) - 0.87)],
        [(s > 0 ? a : b) + s * 9.05, road((s > 0 ? a : b) + s * 9.05) - 0.86], [(s > 0 ? a : b) + s * 1.45, road((s > 0 ? a : b) + s * 1.45) - 0.86]]);
    }
    sheet([FACE - 0.05, FACE + 0.06]) difference() {  // the raised rim of the opening
      polygon(concat(opening_line(i, 0.16), [for (k = [STEPS : -1 : 0]) opening_line(i)[k]]));
    }
    band([a + 0.9, b - 0.9], [FACE - 0.3, FACE - 0.04], [-0.4, -0.1]);  // the dark strip behind the badges
    for (s = [1, -1]) corner(i, s);
  }
  both() {
    parapet(a + 0.95, b - 0.95);
    for (s = [1, -1]) let (x = (s > 0 ? a : b) + s * 2.35) { shield(x, road(x) - 1.55); hole(i, s); plate(i, s); }
  }
  // Ribs under the road, and the smooth plates that they rise from
  material("grey-paint") for (y = RIBS) sheet([y - 0.1, y + 0.1])
    polygon(concat([for (k = RIB) line[k] + [0, 0.05]], [for (k = [len(RIB) - 1 : -1 : 0]) let (p = line[RIB[k]]) [p[0], min(p[1] + 0.9, road(p[0]) - 0.5)]]));
  material("weathered-lead") sheet([-FACE + 0.25, FACE - 0.25]) for (s = [0, 1])
    polygon([for (k = [0 : 4]) line[s ? STEPS - k : k], for (k = [4 : -1 : 0]) let (p = line[s ? STEPS - k : k]) [p[0] + (s ? 0.25 : -0.25), p[1] + 0.1]]);
}

module lantern() {
  material("black-iron") { cylinder(r1 = 0.08, r2 = 0.17, h = 0.14, $fn = 6); translate([0, 0, 0.72]) turned([[0.29, 0], [0.27, 0.07], [0.2, 0.19], [0.05, 0.3]], 6); }
  material("window-glass") translate([0, 0, 0.14]) cylinder(r1 = 0.17, r2 = 0.25, h = 0.58, $fn = 6);
  material("gold-leaf") { translate([0, 0, 0.76]) cylinder(r = 0.3, h = 0.04, $fn = 6); translate([0, 0, 1.0]) cylinder(r1 = 0.055, r2 = 0.02, h = 0.28, $fn = 4); }
}
// Zero is the top of its stone
module lamp() {
  material(IRON) {
    cylinder(r = 0.42, h = 0.3, $fn = 6);
    for (k = [0 : 3]) rotate(45 + k * 90) translate([0.3, 0, 0]) turned([[0.16, 0], [0.15, 0.42], [0.1, 0.5], [0.1, 0.95], [0.16, 1.02], [0, 1.22]], 5);
    turned([[0.2, 0], [0.16, 0.6], [0.14, 2.05], [0.22, 2.16], [0.22, 2.24], [0, 2.25]], 6);
    // Three curved arms in one piece
    sheet([-0.07, 0.07]) difference() {
      polygon([[-0.14, 2.2], [0.14, 2.2], [0.74, 2.86], [0.74, 2.98], [0.1, 3.62], [-0.1, 3.62], [-0.74, 2.98], [-0.74, 2.86]]);
      for (s = [-1, 1]) { translate([s * 0.74, 2.2]) circle(0.68, $fn = 12); translate([s * 0.84, 3.72]) circle(0.78, $fn = 12); }
      translate([0, 2.86]) circle(0.23, $fn = 12);
    }
  }
  material("gold-leaf") {
    translate([0, 0, 2.22]) cylinder(r = 0.24, h = 0.1, $fn = 6);
    for (k = [0 : 3]) rotate(45 + k * 90) translate([0.3, 0, 1.0]) { translate([0, 0, 0.18]) cylinder(r1 = 0.05, r2 = 0.02, h = 0.2, $fn = 3); }
    sheet([-0.09, 0.09]) translate([0, 2.86]) difference() { circle(0.25, $fn = 8); circle(0.18, $fn = 6); }
    for (s = [45, 135]) translate([0, 0, 2.86]) rotate([0, s, 0]) cube([0.4, 0.06, 0.04], center = true);
  }
  for (s = [-0.66, 0.66]) translate([s, 0, 2.95]) lantern();
  translate([0, 0, 3.58]) lantern();
}

// Half of an eight-sided pier, `wide` across its flats
module stone(wide, z) translate([0, 13.45, z[0]]) rotate(22.5) cylinder(r = wide / 2 / cos(22.5), h = z[1] - z[0], $fn = 8);
// The pointed foot, this much bigger all round
function foot(more) = [[-1.65 - more, 0], [1.65 + more, 0], [1.65 + more, 13.9 + more], [0.5, 15.05 + more], [-0.5, 15.05 + more], [-1.65 - more, 13.9 + more]];

module post(x, bank = 0) {
  top = road(x) + RAIL + 0.1;
  both() translate([x, 0, 0]) {
    material(GRANITE) {
      stone(1.75, [SLOPE[0], top - 0.5]);
      stone(2.05, [SLOPE[0], LEDGE - 0.15]);
      hull() { stone(2.05, [LEDGE - 0.2, LEDGE]); stone(1.75, [LEDGE, LEDGE + 0.25]); }
      hull() { stone(1.8, [top - 1.5, top - 1.4]); stone(2.1, [top - 1.25, top - 1.05]); }
      stone(1.95, [top - 1.1, top - 0.25]);
      hull() { stone(2.15, [top - 0.32, top - 0.2]); stone(1.8, [top - 0.05, top]); }
      // The block behind it, on the pavement
      box([-1.15, 12.75, top - 1.15], [1.15, 13.5, top - 0.25]);
      hull() { box([-1.15, 12.7, top - 0.3], [1.15, 13.5, top - 0.2]); box([-1, 12.9, top - 0.1], [1, 13.5, top - 0.03]); }
      if (bank == 0) hull() { translate([0, 0, SLOPE[0] - 0.1]) linear_extrude(0.1) intersection() { polygon(foot(0)); translate([-3, 13]) square([6, 4]); } stone(1.9, [SLOPE[1], SLOPE[1] + 0.05]); }
      else box([bank > 0 ? -1.6 : -4.3, FACE - 1, 2], [bank > 0 ? 4 : 1.6, FACE + 0.15, top - 0.25]);
    }
    material("black-iron") box([-0.85, 12.7, top - 0.98], [0.85, 12.8, top - 0.4]);
    material("red-paint") box([-0.45, 12.67, top - 0.9], [-0.03, 12.75, top - 0.45]);
    material("deep-blue-paint") box([0.03, 12.67, top - 0.9], [0.45, 12.75, top - 0.45]);
    material("gold-paint") for (s = [-0.67, 0.67]) box([s - 0.13, 12.67, top - 0.8], [s + 0.13, 12.75, top - 0.55]);
    translate([0, 13.45, top]) lamp();
  }
  if (bank == 0) translate([x, 0, 0]) both() {
    material("stained-grey-stone") hull() {
      translate([0, 0, SLOPE[0] - 0.12]) linear_extrude(0.1) polygon(foot(-0.02));
      translate([0, 0, 1.5]) linear_extrude(0.1) polygon(foot(0.35));
    }
    material(GRANITE) box([-1.2, 0, SLOPE[0] - 0.3], [1.2, 12.3, road(x) - 0.5]);
  }
}

translate([0, 0, -ZERO]) {
  for (i = [0 : 6]) span(i);
  for (k = [0 : 7]) post(PIERS[k], k == 0 ? -1 : k == 7 ? 1 : 0);
  // The banks that the first and last arches meet
  material("stained-grey-stone") { box([ENDS[0], -13, 1.5], [PIERS[0] + GAP, 13, 8]); box([PIERS[7] - GAP, -13, 1.5], [ENDS[1], 13, 8]); }
  material("tarmac") band(ENDS, [-13.1, 13.1], [-0.55, 0]);
  material("paving") { band(ENDS, [-13.1, KERBS[0]], [-0.1, 0.1]); band(ENDS, [KERBS[1], 13.1], [-0.1, 0.1]); }
  material("granite") for (y = KERBS) band([-118, 122], [y - 0.3, y + 0.3], [-0.1, 0.17]);
  material("white-paint") for (x = [-120 : 6 : 122]) band([x, x + 3], [-0.6, -0.48], [-0.1, 0.012]);
  material("black-iron") for (y = KERBS) for (x = [-117 : POSTS : 121]) translate([x, y, road(x) + 0.17]) rotate(45) cylinder(r1 = 0.2, r2 = 0.15, h = 0.85, $fn = 4);
}
