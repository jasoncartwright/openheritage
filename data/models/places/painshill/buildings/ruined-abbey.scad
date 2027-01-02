use <openheritage-1.scad>

// The Ruined Abbey, a front of plastered brick that stands alone beside the lake, with a broken tower set cornerwise at each
// end. Widths and heights are from the laser survey of 2023 (OpenStreetMap's outline agrees to about 0.3 m). Windows and broken
// tops are measured on two photographs of 2025, one nearly from the front (commons-168747425 is the other, from the right).
THICK = 0.45;            // a guess, from the depth of the window openings
STRING = 4.3;            // foot of the band that runs round the whole front
TOP_STRING = 7.85;       // and of the one round the left tower
LOW = [0.48, 2.85, 1.05];   // lower windows: sill, top of the arch, width
HIGH = [5.1, 7.2, 1.02];    // upper windows
SKIN = 0.12;             // the plaster
PLASTER = "render";
BRICK = "old-red-brick";     // the back was never plastered
GREY = "concrete";       // stains, bands and hoods
WORN = "old-plaster";    // plaster that is dirty but not yet grey

// Corners on the ground, seen from the lake: the left tower's back corner, its front corner, where it meets the front, ...
L0 = [-7.1, 2.2]; L1 = [-8.75, -0.15]; L2 = [-6.95, -2.9]; L3 = [-4.87, -1.37];
C1 = [-3.72, -1.32]; C2 = [3.88, -1.32];
R2 = [6.22, -3.02]; R3 = [7.55, -0.42]; R4 = [6.6, 1.75];

module lancet(at, w) translate([at, w[0]]) arch("pointed", w[2], w[1] - w[0], w[2] * 1.05);
// Two lights under a Y, set back in the middle of the wall. `gone` leaves only the top of it.
module tracery(at, w, gone = 0) material(PLASTER) translate([at, 0, w[0]]) translate([0, 0.27, 0]) rotate([90, 0, 0]) linear_extrude(0.11) {
  h = w[1] - w[0]; r = w[2] * 1.05; b = 0.085;
  intersection() {
    arch("pointed", w[2] + 0.04, h + 0.02, r);
    translate([-2, gone]) square([4, 9]);
    union() {
      difference() { arch("pointed", w[2] + 0.1, h + 0.1, r); offset(delta = -b - 0.02) arch("pointed", w[2], h, r); }
      translate([-b / 2, 0]) square([b, h - r + 0.05]);
      for (s = [-1, 1]) translate([s * w[2] / 2, 0]) difference() {
        offset(delta = b / 2) arch("pointed", w[2], h, r);
        offset(delta = -b / 2) arch("pointed", w[2], h, r);
        translate([-3, -1]) square([6, h - r + 1]);
      }
    }
  }
}
// The raised moulding over a window, which turns out at its feet.
module hood(at, w, drop = 0.12) material(GREY) translate([at, 0, w[0]]) {
  h = w[1] - w[0]; r = w[2] * 1.05;
  slab(0.02, 0.09) difference() {
    intersection() { offset(delta = 0.2) arch("pointed", w[2], h, r); translate([-3, h - r - drop]) square(6); }
    offset(delta = 0.1) arch("pointed", w[2], h, r);
  }
  for (s = [-1, 1]) translate([s * (w[2] / 2 + 0.2), 0, h - r - drop]) box([-0.11, -0.09, -0.05], [0.11, 0.02, 0.04]);
}
// One straight piece of wall: plaster towards the lake, stained grey above the band, and bare brick behind, with a broken top.
// What follows is cut out of it, and its sides are plastered.
// `ends` moves the two ends of the brick, in or out, so that it stays behind the plaster at a corner.
// `clean` is how high the plaster is still cream.
module wall(from, to, tops, ends = [0, 0], clean = STRING) {
  long = norm(to - from);
  module all() polygon(concat([[0, -0.5], [long, -0.5]], [for (i = [len(tops) - 1 : -1 : 0]) tops[i]]));
  module bricks() { intersection() { all(); translate([ends[0], -1]) square([long - ends[0] + ends[1], 20]); } for (e = [0, 1]) if (ends[e] * (e * 2 - 1) > 0) translate([e == 0 ? ends[0] : long - 0.01, -0.5]) square([abs(ends[e]) + 0.01, 0.5 + tops[e * (len(tops) - 1)][1]]); }
  seed = round(long * 100 + from[0] * 10 + from[1]); n = max(2, ceil(long / 0.22)); u = rands(0, 1, 6 * n + 12, seed);
  function x(k) = long * k / n;
  function high(k) = lookup(min(max(x(k), 0.01), long - 0.01), tops);
  module skin(stuff, proud) material(stuff) slab(0.02, proud) difference() { intersection() { all(); children(0); } children(1); }
  stand(from, to) {
    material(PLASTER) slab(SKIN) difference() { intersection() { all(); translate([-1, -1]) square([long + 2, clean + 1]); } children(); }
    material(WORN) slab(SKIN) difference() { intersection() { all(); translate([-1, clean]) square([long + 2, 20]); } children(); }
    // Rain has stained it: grey down from the broken top, in streaks under each band, and up from the ground.
    skin(GREY, 0.008) { polygon(concat([[0, 20], [long, 20]], [for (k = [n : -1 : 0]) [x(k), max(high(k) - 0.15 - 0.75 * pow(u[k], 2) - 0.25 * sin(x(k) * 110 + seed), clean - 0.3)]])); union() children(); }
    for (z = [STRING, TOP_STRING]) if (z < clean + 0.1) skin(z == STRING ? GREY : WORN, 0.005) {
      union() {
        polygon(concat([[0, z + 0.02], [long, z + 0.02]], [for (k = [n : -1 : 0]) [x(k), z - 0.05 - 0.14 * u[k + n + 1]]]));
      for (b = [0 : ceil(long * 1.5)]) let (c = 0.1 + (long - 0.2) * u[b + 9], w = 0.03 + 0.1 * u[b + n], d = 0.25 + 1.1 * pow(u[b + 2 * n], 2)) polygon([[c - w, z], [c + w, z], [c + w * 0.8, z - d * 0.6], [c + w * 0.2, z - d], [c - w * 0.5, z - d * 0.85]]);
      }
      union() children();
    }
    skin(WORN, 0.004) { polygon(concat([[0, clean - 0.5], [long, clean - 0.5]], [for (k = [n : -1 : 0]) [x(k), clean - 0.55 - 0.9 * pow(u[k + 2 * n + 2], 2)]])); union() children(); }
    for (b = [0 : 3]) let (c = u[b] * long, d = 0.9 + u[b + 5] * (clean - 1.6)) skin(WORN, 0.003) { polygon([for (k = [0 : 15]) [c + (0.2 + 0.5 * u[k + 3]) * cos(k * 24), d + (0.3 + 0.7 * u[k + 7]) * sin(k * 24)]]); union() children(); }
    skin(WORN, 0.006) { polygon(concat([[0, -0.4], [long, -0.4]], [for (k = [n : -1 : 0]) [x(k), 0.32 + 0.35 * pow(u[k + 3 * n + 3], 2)]])); union() children(); }
    // The plaster has broken away along the top, so that the brick shows, and bricks stick up.
    spire = max([for (p = tops) p[1]]) > 9.2;   // the tall pieces of the left tower have kept more of theirs
    skin(BRICK, 0.011) {
      if (spire) difference() { translate([-1, 8.5]) square([long + 2, 9]); offset(delta = -0.07) polygon(concat([[-1, 0], [long + 1, 0], [long + 1, tops[len(tops) - 1][1]]], [for (i = [len(tops) - 1 : -1 : 0]) tops[i]], [[-1, tops[0][1]]])); }
      else polygon(concat([[0, 20], [long, 20]], [for (k = [n : -1 : 0]) [x(k), high(k) + 0.04 - 0.26 * u[k + 4 * n + 4]]]));
      union() children();
    }
    for (k = [1 : n - 1]) let (q = u[k + 5 * n + 5], z = min(high(k - 0.4), high(k), high(k + 0.4))) if (!spire && q > 0.25 && abs(high(k - 0.5) - high(k + 0.5)) < 0.5) material(BRICK)
      translate([x(k), SKIN + 0.12 * (q - 0.3), z - 0.06]) rotate([0, 0, (q - 0.5) * 24]) translate([-0.12, -0.05, 0]) cube([0.15 + 0.1 * q, 0.3, 0.08 + 0.14 * q * q]);
    material(BRICK) translate([0, SKIN - 0.01, 0]) slab(THICK - SKIN) difference() { bricks(); children(); }
    material(PLASTER) translate([0, SKIN, 0]) slab(THICK - SKIN + 0.02) difference() { intersection() { all(); offset(delta = 0.07) children(); } children(); }
  }
}
module band(from, to, z) stand(from, to) material(GREY) { box([-0.02, -0.07, z], [norm(to - from) + 0.02, 0.05, z + 0.2]); box([-0.02, -0.035, z - 0.05], [norm(to - from) + 0.02, 0.05, z + 0.25]); }

// The left tower. Its front corner is the tallest piece that is left, between the halves of two broken windows.
LT1 = [[0, 9.15], [0.15, 9.45], [0.6, 9.6], [1.05, 9.55], [1.15, 9.45], [1.15, 8.45], [2.3, 8.45], [2.35, 9.1], [2.5, 9.55], [2.4, 9.9], [2.05, 10.35], [2.1, 10.65], [2.4, 10.85], [2.5, 11.2], [2.72, 11.35], [2.9, 11.75], [3.28, 11.85]];
LT2 = [[0, 11.85], [0.28, 11.82], [0.42, 11.5], [0.6, 11.25], [0.72, 10.95], [1.2, 10.65], [1.27, 10.4], [1.05, 10.2], [0.85, 9.8], [0.74, 9.3], [0.72, 8.45], [1.4, 8.45], [1.4, 9.35], [1.9, 9.36], [2.05, 9.15], [2.3, 9.05], [2.42, 8.7], [2.58, 8.6]];
LT3 = [[0, 8.6], [0.1, 8.45], [0.28, 8], [0.25, 7.5], [0.42, 7.1], [0.56, 6.7], [0.73, 6.35], [0.95, 6], [1.15, 5.85]];
wall(L1, L2, LT1, [0.16, -0.16], TOP_STRING) { lancet(1.65, LOW); lancet(1.65, HIGH); }
wall(L2, L3, LT2, [0.16, 0], TOP_STRING) { lancet(1.24, LOW); lancet(1.24, HIGH); }
wall(L3, C1, LT3, [0, 0], 6.6);
for (w = [LOW, HIGH]) { stand(L1, L2) { tracery(1.65, w); hood(1.65, w); } stand(L2, L3) { tracery(1.24, w); hood(1.24, w); } }
band(L1, L2, STRING); band(L2, L3, STRING); band(L3, C1, STRING); band(L1, L2, TOP_STRING); band(L2, L3, TOP_STRING);

// Its back side, then a wall that runs away from the lake and comes down in steps.
wall(L0, L1, [[0, 8.6], [0.5, 8.7], [0.55, 8.35], [1.45, 8.4], [1.55, 9.3], [2.87, 9.15]], [0, -0.16], TOP_STRING) { lancet(1.5, LOW); lancet(1.5, HIGH); }   // from commons-116201663
stand(L0, L1) for (w = [LOW, HIGH]) { tracery(1.5, w); hood(1.5, w); }
band(L0, L1, TOP_STRING); band(L0, L1, STRING);
RAKE = [[0, 1.3], [0.5, 1.75], [0.55, 2.1], [1, 2.25], [1.05, 2.7], [1.45, 2.95], [1.5, 3.5], [1.85, 3.8], [1.9, 4.4], [2.2, 4.8], [2.25, 5.3], [2.6, 5.55], [3, 5.9], [3.4, 6.3]];
wall([-6.95, 5.6], L0, RAKE);

// The middle, with a door between two windows and one whole window left above.
MID = [[0, 5.85], [0.22, 5.75], [0.24, 5.3], [0.34, 5.12], [0.45, 5.15], [0.58, 5.45], [1.15, 5.45], [1.23, 5.8], [1.45, 5.95], [1.7, 5.97], [1.9, 5.78], [2.2, 5.5], [2.58, 5.25], [2.6, 5.05], [3.6, 5.05], [3.7, 5.35], [4, 5.45], [4.05, 5.85], [4.3, 6.2], [4.55, 6.4], [4.65, 6.75], [4.95, 7], [5.3, 7.4], [5.8, 7.5], [6.25, 7.35], [6.5, 7.05], [6.85, 6.75], [7.1, 6.4], [7.3, 6.38], [7.6, 6.25]];
wall(C1, C2, MID, [0, 0.15]) { for (x = [0.72, 5.88]) lancet(x, LOW); lancet(5.88, HIGH); translate([3.35, -0.1]) arch("pointed", 1.32, 2.68, 1.3); }
band(C1, C2, STRING);
stand(C1, C2) {
  for (x = [0.72, 5.88]) { tracery(x, LOW); hood(x, LOW); }
  tracery(5.88, HIGH); hood(5.88, HIGH);
  // The door: a pointed arch in a square frame, with a stone step.
  material(GREY) translate([3.35, 0, 0]) {
    slab(0.02, 0.06) difference() { translate([-0.84, 0]) square([1.68, 2.84]); translate([-0.76, -0.1]) square([1.52, 2.86]); }
    slab(0.02, 0.09) difference() { offset(delta = 0.12) arch("pointed", 1.32, 2.58, 1.3); translate([0, -0.2]) arch("pointed", 1.32, 2.78, 1.3); }
    box([-0.84, -0.3, -0.4], [0.84, 0.5, 0.1]);
  }
}

// The right tower, lower and hung with ivy. Of one upper window only the sides are left.
RT1 = [[0, 6.2], [0.56, 5.8], [0.9, 5.6], [0.92, 5.1], [1.98, 5.1], [2, 5.7], [2.12, 6.3], [1.95, 6.9], [1.7, 7.2], [2.1, 7.35], [2.85, 7.45]];
RT2 = [[0, 7.5], [0.55, 7.47], [0.6, 7.3], [1.1, 7.28], [1.5, 7.15], [1.8, 6.95], [1.85, 6.75], [2.1, 6.6], [2.15, 6.35], [2.4, 6.2], [2.45, 5.95], [2.92, 5.9]];   // from commons-112791316
wall(C2, R2, RT1, [-0.15, -0.16]) lancet(1.42, LOW);
SIDE = [5.05, 6.85, 1];   // its upper window, a little lower
wall(R2, R3, RT2, [0.16, -0.16]) { lancet(1.44, LOW); lancet(1.44, SIDE); }
band(C2, R2, STRING); band(R2, R3, STRING);
stand(C2, R2) { tracery(1.42, LOW); hood(1.42, LOW); }
stand(R2, R3) { tracery(1.44, LOW); hood(1.44, LOW); tracery(1.44, SIDE, 0.8); hood(1.44, SIDE); material(GREY) box([0.9, 0.12, SIDE[0]], [1.98, 0.3, 5.55]); }

// The same on this side, where bushes hide most of it. Its window and its top are from commons-4611589, and how it runs back is a guess.
wall(R3, R4, [[0, 5.95], [0.6, 5.9], [1, 6.2], [1.6, 6.25], [2, 5.8], [2.37, 5.5]], [0.16, 0]) lancet(1.05, LOW);
stand(R3, R4) { tracery(1.05, LOW); hood(1.05, LOW); }
band(R3, R4, STRING);
wall(R4, [6.4, 5.1], [for (i = [len(RAKE) - 1 : -1 : 0]) [3.4 - RAKE[i][0], RAKE[i][1] * 0.72]]);

// Ivy: ragged sheets of leaves that lie flat on a wall, as in stand(). Each is [along, height, how wide, how high].
LEAF = "yew-hedge"; LIGHT = "loose-leaves";
module ragged(w, h, seed) { u = rands(0.5, 1.25, 10, seed); polygon([for (k = [0 : 9]) [w / 2 * u[k] * cos(k * 36), h / 2 * u[k] * sin(k * 36)]]); }
module ivy(sheets, seed) for (i = [0 : len(sheets) - 1]) let (p = sheets[i], q = rands(-1, 1, 4, seed + i)) translate([p[0], 0, p[1]]) {
  material(LEAF) slab(THICK + 0.06, 0.05 + 0.03 * q[0]) ragged(p[2], p[3], seed + i * 7);
  for (k = [0 : 2]) material(k == 1 ? LIGHT : LEAF) translate([q[k] * p[2] * 0.3, -0.07 - 0.04 * k, q[k + 1] * p[3] * 0.3]) rotate([8 * q[1], 0, 12 * q[2]]) slab(0.02) ragged(p[2] * 0.75, p[3] * 0.7, seed + i * 7 + k + 3);
}
// A shrub: many flat sprays of leaves round a dark middle, [x, y, how wide, how high].
module shrub(p, seed) translate([p[0], p[1], 0]) {
  material(LEAF) for (k = [0 : 4]) let (q = rands(-1, 1, 3, seed + k)) translate([q[0] * p[2] * 0.22, q[1] * p[2] * 0.22, p[3] * (0.3 + 0.1 * k)]) rotate(q[2] * 90) scale([p[2] * (0.42 - 0.05 * k), p[2] * (0.38 - 0.04 * k), p[3] * 0.34]) sphere(r = 1, $fn = 9);
  n = ceil(9 + 4 * p[2] * p[3]);
  for (k = [0 : n - 1]) let (q = rands(0, 1, 5, seed + 50 + k), a = k * 137.5, up = pow(q[0], 0.8), r = p[2] / 2 * sqrt(max(0.08, 1 - pow(up * 1.5 - 0.5, 2)))) material(k % 3 == 0 ? LIGHT : LEAF)
    translate([r * cos(a), r * sin(a), p[3] * (0.1 + 0.86 * up)]) rotate([0, 0, a + 90]) rotate([-30 - 45 * up + 30 * (q[1] - 0.5), 30 * (q[2] - 0.5), 0]) rotate([90, 0, 0]) linear_extrude(0.03) ragged(0.5 + 0.4 * q[3], 0.45 + 0.35 * q[4], seed + k * 3);
}
// It hangs over the right tower and climbs its side.
stand(C2, R2) ivy([[0.75, 5.95, 0.7, 0.7], [1.2, 5.55, 0.9, 0.9], [1.6, 5.25, 0.8, 1], [1.95, 5.8, 0.55, 1], [1.95, 6.5, 0.5, 0.9], [1.9, 7.15, 0.6, 0.7], [2.3, 7.5, 0.8, 0.5], [0.35, 6.1, 0.5, 0.35]], 11);
stand(R2, R3) ivy([[0.3, 7.5, 0.7, 0.4], [0.95, 7.35, 0.8, 0.4], [1.6, 7.1, 0.7, 0.5], [2.1, 6.55, 0.6, 0.7], [2.5, 6, 0.6, 0.7], [1.75, 2.8, 0.5, 0.9], [2.1, 2.2, 0.7, 1.1], [2.35, 1.4, 0.9, 1.2], [2.3, 0.6, 1.2, 1.3]], 41);
// Shrubs at its foot, and at both ends, from commons-168747491 and commons-112791316.
for (b = [[-5.5, -2.6, 0.9, 0.7], [-4.6, -2.15, 1.3, 1.15], [-3.7, -1.95, 1, 0.75], [6.35, -3.2, 0.7, 1.05], [8.1, -0.3, 1.4, 1.5], [8.9, 1.1, 1.9, 2.1], [8.4, 2.7, 1.9, 1.9], [10.2, 2.3, 1.6, 1.4],
  [-9.3, 1.6, 1.5, 1.6], [-10, 3, 2, 2.1], [-8.7, 3.6, 1.7, 1.9], [-11.6, 2.6, 1.5, 1.2]]) shrub(b, round(200 + b[0] * 20));

// A plain foot that stands out a little, all along the front.
for (w = [[L0, L1], [L1, L2], [L2, L3], [L3, C1], [C1, C1 + [2.68, 0]], [C1 + [4.02, 0], C2], [C2, R2], [R2, R3], [R3, R4]]) stand(w[0], w[1]) material(GREY) box([-0.03, -0.05, -0.5], [norm(w[1] - w[0]) + 0.03, 0.05, 0.28]);
