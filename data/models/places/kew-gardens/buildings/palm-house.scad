// The Palm House. Lengths are in metres, and zero is the terrace it stands on, 6.5 m above sea level.
// Every size is from the laser points. y runs along the house, and minus y is its southern end. The curve of the ribs turned out
// to be the same everywhere, at a different distance from the middle, so it is given once.

use <openheritage-1.scad>

// The curve of a rib: [how far out from the foot of its lantern, height]
LOW = [[0, 7.85], [0.9, 7.55], [1.9, 7.0], [2.8, 6.25], [3.6, 5.35], [4.25, 4.4], [4.75, 3.35], [5.0, 2.2], [5.08, 0.8]];
HIGH = [[0, 16.9], [0.9, 16.45], [1.9, 15.8], [2.8, 14.95], [3.6, 14.0], [4.25, 12.9], [4.75, 11.9], [5.0, 11.0], [5.08, 10.2]];

WING = 2.2;               // half the width of a wing's lantern
WING_FROM = 17;           // a wing begins inside the lower roof of the middle
WING_TO = 48;             // where its round end begins
MIDDLE = [10.05, 15.75];  // half the size of the gallery round the crown, which its lower ribs lean on
MIDDLE_Y = 0.2;
CROWN = [2.85, 8.5];      // half the size of the crown's lantern
WALL = [8.1, 10.2];       // the upright windows under the crown, from and to
WALL_OUT = [7.95, 13.6];
BAY = 3.8;                // from one big rib to the next. 12 ft 6 in
BARS = 4;                 // glazing bars in each bay. There are really about 16
IRON = "fresh-white-paint";

function cross3(a, b) = [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
function unit(v) = v / max(norm(v), 1e-6);

// A flat piece with four corners, anticlockwise from outside
module sheet(a, b, c, d, t = 0.03) {
  n = unit(cross3(c - a, d - b)) * t;
  polyhedron([a, b, c, d, a - n, b - n, c - n, d - n], [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]);
}
// A square bar along a list of points
module rod(points, w) { for (i = [0 : len(points) - 2]) bar(points[i], points[i + 1], w); }

// A curved rib, three-sided to keep it light. `side` is the level direction across it
module rib(points, side, w) {
  n = len(points);
  function out(i) = unit(cross3(points[min(i + 1, n - 1)] - points[max(i - 1, 0)], side));
  corners = [for (i = [0 : n - 1]) each [points[i] + side * w / 2 + out(i) * 0.012, points[i] - side * w / 2 + out(i) * 0.012, points[i] + out(i) * w * 0.7]];
  polyhedron(corners, concat([[0, 1, 2], [3 * n - 1, 3 * n - 2, 3 * n - 3]],
    [for (i = [0 : n - 2], k = [0 : 2]) let (a = 3 * i + k, b = 3 * i + (k + 1) % 3) [b, a, a + 3, b + 3]]));
}

// One side of a glass house: from p, along u for `length`, with the ribs going out towards v.
// `left` and `right` say whether an end meets another side at a corner
module slope(p, u, v, length, curve, left = true, right = true) {
  n = max(1, round(length / BAY));
  w = length / n;
  last = len(curve) - 1;
  reach = curve[last][0];
  function at(s, i) = [p[0] + u[0] * s + v[0] * curve[i][0], p[1] + u[1] * s + v[1] * curve[i][0], curve[i][1]];
  material("glass") for (i = [0 : last - 1]) sheet(at(left ? -curve[i + 1][0] : 0, i + 1), at(length + (right ? curve[i + 1][0] : 0), i + 1),
    at(length + (right ? max(0.01, curve[i][0]) : 0), i), at(left ? -max(0.01, curve[i][0]) : 0, i));
  material(IRON) {
    for (k = [0 : n]) rib([for (i = [0 : last]) at(k * w, i)], [u[0], u[1], 0], 0.17);
    for (k = [0 : n - 1], b = [1 : BARS - 1]) rib([for (i = [0 : last]) at((k + b / BARS) * w, i)], [u[0], u[1], 0], 0.06);
    // shorter bars that stop at the corner
    for (e = [left ? -1 : 0, right ? 1 : 0], j = [1 : 5]) let (s = j * 0.95, begin = first_past(curve, s))
      if (e != 0 && begin < last) rib([for (i = [begin : last]) at((e > 0 ? length : 0) + e * s, i)], [u[0], u[1], 0], j % 4 == 0 ? 0.13 : 0.06);
    if (right) rod([for (i = [0 : last]) at(length + curve[i][0], i)], 0.2);
    for (i = [4]) rod([at(left ? -curve[i][0] : 0, i), at(length + (right ? curve[i][0] : 0), i)], 0.05);
  }
}
function first_past(curve, s, i = 0) = i >= len(curve) - 1 || curve[i][0] >= s - 0.01 ? i : first_past(curve, s, i + 1);

// The round end of a wing
module apse(y, turn) {
  last = len(LOW) - 1;
  n = 6;
  function at(a, i) = let (r = WING + LOW[i][0]) [r * cos(a), r * sin(a), LOW[i][1]];
  translate([0, y, 0]) rotate(turn) {
    material("glass") for (k = [0 : 2 * n - 1], i = [0 : last - 1]) let (a = k * 90 / n + 0.5, b = (k + 1) * 90 / n - 0.5) sheet(at(a, i + 1), at(b, i + 1), at(b, i), at(a, i));
    material(IRON) {
      for (k = [0 : 2 * n]) rib([for (i = [0 : last]) at(k * 90 / n, i)], [-sin(k * 90 / n), cos(k * 90 / n), 0], k % 2 ? 0.08 : 0.17);
      for (k = [0 : 2 * n - 1], i = [4]) rod([at(k * 90 / n, i), at((k + 1) * 90 / n, i)], 0.05);
    }
  }
}

// The long glass box on top of a roof, with a curved lid
module lantern(half, y0, y1, z0, z1, top, round0 = false, round1 = false) {
  module plan(grow = 0) {
    translate([-half - grow, y0 - grow]) square([2 * (half + grow), y1 - y0 + 2 * grow]);
    if (round0) translate([0, y0]) circle(half + grow, $fn = 24);
    if (round1) translate([0, y1]) circle(half + grow, $fn = 24);
  }
  rise = top - z1;
  n = round((y1 - y0) / 1.9);
  material(IRON) {
    for (z = [z0 - 0.06, z1 - 0.12]) translate([0, 0, z]) linear_extrude(0.16) difference() { plan(0.08); plan(-0.12); }
    for (k = [0 : n], s = [-1, 1]) translate([s * half - 0.05, y0 + k * (y1 - y0) / n - 0.05, z0]) cube([0.1, 0.1, z1 - z0]);
    if (!round0) for (x = [-0.5, 0, 0.5]) translate([x * half * 2 - 0.05, y0 - 0.05, z0]) cube([0.1, 0.1, z1 - z0]);
    if (!round1) for (x = [-0.5, 0, 0.5]) translate([x * half * 2 - 0.05, y1 - 0.05, z0]) cube([0.1, 0.1, z1 - z0]);
    for (e = [[round0, y0, 180], [round1, y1, 0]]) if (e[0]) translate([0, e[1], 0]) rotate(e[2]) for (a = [0 : 30 : 180]) rotate(a) translate([half - 0.05, -0.05, z0]) cube([0.1, 0.1, z1 - z0]);
    // ribs of the lid
    for (k = [0 : n]) translate([0, y0 + k * (y1 - y0) / n, 0]) rod([for (a = [0 : 30 : 180]) [half * cos(a), 0, z1 + (rise + 0.02) * sin(a)]], 0.08);
  }
  material("glass") {
    w = (y1 - y0) / n;
    for (k = [0 : n - 1]) {
      for (s = [-1, 1]) translate([s * half - 0.02, y0 + k * w + 0.06, z0 + 0.1]) cube([0.04, w - 0.12, z1 - z0 - 0.2]);
      for (a = [0 : 30 : 150]) let (c = half * cos(a), d = half * cos(a + 30), e = z1 + rise * sin(a), f = z1 + rise * sin(a + 30))
        sheet([c, y0 + k * w + 0.05, e], [c, y0 + (k + 1) * w - 0.05, e], [d, y0 + (k + 1) * w - 0.05, f], [d, y0 + k * w + 0.05, f]);
    }
    for (e = [[round0, y0], [round1, y1]]) if (!e[0]) translate([-half, e[1] - 0.02, z0 + 0.1]) cube([2 * half, 0.04, z1 - z0 - 0.2]);
    for (e = [[round0, y0, 180], [round1, y1, 0]]) if (e[0]) translate([0, e[1], 0]) rotate(e[2]) for (a = [0 : 30 : 150]) {
      p = half * [cos(a), sin(a)]; q = half * [cos(a + 30), sin(a + 30)];
      sheet([p[0], p[1], z0 + 0.1], [q[0], q[1], z0 + 0.1], [q[0], q[1], z1 - 0.1], [p[0], p[1], z1 - 0.1]);
      for (r = [0, 30, 60]) let (r0 = cos(r), r1 = max(0.02, cos(r + 30)), h0 = z1 + rise * sin(r), h1 = z1 + rise * sin(r + 30))
        sheet([p[0] * r0, p[1] * r0, h0], [q[0] * r0, q[1] * r0, h0], [q[0] * r1, q[1] * r1, h1], [p[0] * r1, p[1] * r1, h1]);
    }
  }
  for (e = [[round0, y0], [round1, y1]]) if (!e[0]) material("glass") translate([0, e[1] + 0.02, z1]) rotate([90, 0, 0]) linear_extrude(0.04) intersection() { scale([half, rise]) circle(1, $fn = 24); translate([-half, 0]) square([2 * half, rise]); }
}

// The stone foot that everything stands on
module foot() {
  module line(grow) {
    w = WING + 5.08 + grow;
    for (s = [-1, 1]) { translate([-w, s > 0 ? 0 : -WING_TO]) square([2 * w, WING_TO]); translate([0, s * WING_TO]) circle(w, $fn = 48); }
    translate([-MIDDLE[0] - 5.08 - grow, MIDDLE_Y - MIDDLE[1] - 5.08 - grow]) square(2 * [MIDDLE[0] + 5.08 + grow, MIDDLE[1] + 5.08 + grow]);
  }
  material("portland-stone") translate([0, 0, -0.5]) linear_extrude(0.95) difference() { line(0.85); line(-0.3); }
  material("portland-stone") translate([0, 0, 0.44]) linear_extrude(0.4) difference() { line(0.12); line(-0.3); }
}
material("york-stone") translate([0, 0, -0.4]) linear_extrude(0.45) { translate([-7, -50]) square([14, 100]); translate([-14.5, -20]) square([29, 40.4]); }

// The entrances in the middle of each long side: a tall round-headed box of glass
module great_door() {
  wide = 3.5;
  out = 15.55;
  top = 8.25;
  material(IRON) {
    translate([out, 0, 0]) rotate([90, 0, 90]) linear_extrude(0.16) difference() {
      arch("round", wide, top);
      offset(delta = -0.28) translate([0, -0.3]) arch("round", wide, top + 0.3);
    }
    translate([out + 0.02, 0, 0]) rotate([90, 0, 90]) linear_extrude(0.1) intersection() {
      arch("round", wide, top);
      union() { for (x = [-0.62, 0.52]) translate([x, 0]) square([0.1, top]); for (z = [2.5, 3.6, 4.7, 5.8, 6.8]) translate([-wide / 2, z]) square([wide, z == 2.5 ? 0.2 : 0.08]); }
    }
    for (x = [out - 1.6, out - 3.2, out - 4.8]) translate([x, 0, 0]) rotate([90, 0, 90]) linear_extrude(0.08) difference() {
      translate([0, 6.3 - 0]) arch("round", wide, top - 6.3);
      translate([0, 6.2]) offset(delta = -0.09) arch("round", wide, top - 6.2);
    }
    for (y = [-wide / 2, wide / 2 - 0.1]) { translate([out - 5, y, 6.4]) cube([5, 0.1, 0.12]); translate([out - 2.2, y, 3.9]) cube([2.2, 0.1, 0.1]); }
  }
  material("glass") {
    translate([out + 0.05, 0, 0.1]) rotate([90, 0, 90]) linear_extrude(0.03) offset(delta = -0.2) arch("round", wide, top - 0.1);
    for (a = [0 : 30 : 150]) let (r = wide / 2, p = [r * cos(a), top - r + r * sin(a)], q = [r * cos(a + 30), top - r + r * sin(a + 30)])
      for (k = [0 : 2]) sheet([out - (k + 1) * 1.6 + 0.05, p[0], p[1]], [out - k * 1.6 - 0.05, p[0], p[1]], [out - k * 1.6 - 0.05, q[0], q[1]], [out - (k + 1) * 1.6 + 0.05, q[0], q[1]]);
    for (s = [-1, 1]) for (z = [0.9, 3.9]) translate([out - (z > 3 ? 3.4 : 0.9), s * wide / 2 - 0.02, z]) cube([z > 3 ? 3.4 : 0.9, 0.04, 2.6]);
  }
}
// The small porches at the two ends
module end_door() {
  for (s = [-1, 1]) material(IRON) translate([s * 1.0 - 0.1, 52, 0]) cube([0.2, 4.4, 3.2]);
  material("portland-stone") translate([-1.25, 52, 3.1]) cube([2.5, 4.6, 0.22]);
  material(IRON) translate([-1.05, 56.15, 0]) { for (x = [0, 1.0, 2.0]) translate([x, 0, 0]) cube([0.1, 0.12, 3.2]); for (z = [0, 2.25, 3.0]) translate([0, 0, z]) cube([2.1, 0.12, 0.12]); }
  material("glass") translate([-1, 56.2, 0.1]) cube([2, 0.04, 3]);
}

// What grows inside, only as shapes. The palms themselves aren't measured
module palm(x, y, h, r) translate([x, y, 0]) {
  material("bark") cylinder(r1 = 0.2, r2 = 0.13, h = h - 0.4, $fn = 7);
  material("climbing-leaves") for (k = [0 : 4]) rotate(k * 72 + x * 31 + y * 17) {
    a = [0, 0, h - 0.5]; b = [r * 0.5, 0, h + 0.5 - 0.25 * (k % 3)]; c = [r, 0, h - 0.5 - 0.5 * (k % 3)];
    for (q = [[a, b, 0.1, 0.34], [b, c, 0.34, 0.06]]) polyhedron(
      [q[0] + [0, -q[2], 0], q[0] + [0, q[2], 0], q[1] + [0, q[3], 0], q[1] + [0, -q[3], 0], q[0] + [0, 0, 0.14], q[1] + [0, 0, 0.14]],
      [[0, 1, 2, 3], [4, 1, 0], [5, 3, 2], [0, 3, 5, 4], [1, 4, 5, 2]]);
  }
}
module shrubs(x, y, sx, sy, h) material("climbing-leaves") translate([x, y, 0]) scale([sx, sy, h]) sphere(1, $fn = 7);

module inside() {
  for (s = [-1, 1], y = [23 : 4.4 : 50]) let (k = (y * 7.3 + s * 3) % 4) {
    palm(s * (1.6 + k * 0.35), y, 4.6 + k * 0.5, 2.1);
    palm(-s * 2.4, -y, 4.4 + ((k + 2) % 4) * 0.5, 2.1);
    for (e = [-1, 1]) shrubs(s * 3.6, e * (y + 1), 1.6, 1.7, 2.2 + k * 0.35);
  }
  for (x = [-10.5, -5, 5, 10.5], y = [-15 : 5 : 15]) let (k = (x * 3.1 + y * 5.7 + 100) % 3) {
    if (abs(x) < 6 && abs(y) < 11) palm(x, y, 9.5 + k * 1.3, 2.8); else palm(x, y, 4.6 + k * 0.5, 2.3);
    shrubs(x, y + 2, 2, 2.1, 2.6 + k * 0.5);
  }
}

foot();
inside();
for (s = [0, 180]) rotate(s) {
  // wings
  slope([WING, WING_FROM], [0, 1], [1, 0], WING_TO - WING_FROM, LOW, false, false);
  slope([-WING, WING_TO], [0, -1], [-1, 0], WING_TO - WING_FROM, LOW, false, false);
  apse(WING_TO, 0);
  end_door();
}
lantern(WING, WALL_OUT[1] + MIDDLE_Y, WING_TO, 7.85, 8.9, 9.9, round1 = true);
mirror([0, 1, 0]) lantern(WING, WALL_OUT[1] - MIDDLE_Y, WING_TO, 7.85, 8.9, 9.9, round1 = true);
// wings run on under the gallery
translate([0, MIDDLE_Y, 0]) {
  for (s = [0, 180]) rotate(s) {
    slope([MIDDLE[0], -MIDDLE[1]], [0, 1], [1, 0], 2 * MIDDLE[1], LOW);
    // between a wing and the corner the lower roof faces along the house
    slope([MIDDLE[0], MIDDLE[1]], [-1, 0], [0, 1], MIDDLE[0] - WING - 1, LOW, true, false);
    slope([-WING - 1, MIDDLE[1]], [-1, 0], [0, 1], MIDDLE[0] - WING - 1, LOW, false, true);
    slope([CROWN[0], -CROWN[1]], [0, 1], [1, 0], 2 * CROWN[1], HIGH);
    slope([CROWN[0], CROWN[1]], [-1, 0], [0, 1], 2 * CROWN[0], HIGH);
    great_door();
  }
  // the gallery outside the crown, and its upright windows
  material(IRON) translate([0, 0, WALL[0] - 0.2]) linear_extrude(0.14) difference() {
    square(2 * (MIDDLE + [0.1, 0.1]), center = true);
    square(2 * (WALL_OUT - [0.2, 0.2]), center = true);
  }
  material(IRON) for (z = [WALL[0] - 0.1, WALL[1] - 0.12]) translate([0, 0, z]) linear_extrude(0.2) difference() { square(2 * (WALL_OUT + [0.06, 0.06]), center = true); square(2 * (WALL_OUT - [0.12, 0.12]), center = true); }
  for (s = [0, 180]) rotate(s) {
    for (k = [0 : 20]) let (y = -WALL_OUT[1] + k * 2 * WALL_OUT[1] / 20) {
      material(IRON) translate([WALL_OUT[0] - 0.06, y - 0.06, WALL[0]]) cube([0.12, 0.12, WALL[1] - WALL[0]]);
      if (k < 20) material("glass") translate([WALL_OUT[0] - 0.02, y + 0.08, WALL[0] + 0.1]) cube([0.04, 2 * WALL_OUT[1] / 20 - 0.16, WALL[1] - WALL[0] - 0.2]);
    }
    for (k = [0 : 11]) let (x = -WALL_OUT[0] + k * 2 * WALL_OUT[0] / 12) {
      material(IRON) translate([x - 0.06, WALL_OUT[1] - 0.06, WALL[0]]) cube([0.12, 0.12, WALL[1] - WALL[0]]);
      material("glass") translate([x + 0.08, WALL_OUT[1] - 0.02, WALL[0] + 0.1]) cube([2 * WALL_OUT[0] / 12 - 0.16, 0.04, WALL[1] - WALL[0] - 0.2]);
    }
  }
  railings([for (p = [[1, 1], [-1, 1], [-1, -1], [1, -1], [1, 1]]) [p[0] * MIDDLE[0], p[1] * MIDDLE[1], WALL[0] - 0.05]], height = 0.9, iron = IRON, gap = 0.95, post = 3.8, heads = "none");
  lantern(CROWN[0], -CROWN[1], CROWN[1], 16.9, 17.85, 19.0);
}
