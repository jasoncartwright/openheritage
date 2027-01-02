// The fence of split pales round the windmill, its two gates, the sign and the hedge beside the track. Lengths are in metres,
// x is east, y is north and zero is the middle of the windmill. The lines and heights are from the laser survey of 2021.

use <openheritage-1.scad>

PALE = "bleached-oak";
// each [x, y, height of the ground]
FIELD = [[-6.30, 15.40, -0.22], [-10.01, 8.31, -0.26], [-13.72, 1.22, -0.30], [-17.43, -5.87, -0.43], [-19.29, -9.41, -0.66],
         [-21.14, -12.96, -0.96], [-23.00, -16.50, -1.30], [-16.36, -20.60, -1.15], [-9.72, -24.70, -1.03], [-6.40, -26.75, -1.00]];
TRACK = [[11.20, -7.50, 0.18], [10.50, -9.50, 0.27], [9.90, -12.80, 0.27], [8.30, -16.00, 0.22]];
HEDGE = [[-6.30, 14.10, -0.17], [-2.44, 12.43, -0.04], [1.42, 10.76, 0.07], [5.28, 9.09, 0.14], [9.14, 7.42, 0.07], [13.00, 5.75, 0.07]];
FIELD_GATE = [[-4.80, 18.30, -0.25], [-6.30, 15.40, -0.22]];
TRACK_GATE = [[11.20, -7.50, 0.18], [13.70, -5.85, 0.03]];
SIGN = [12.04, -8.58, 0.09];
GAP = 0.215;           // between the middles of the pales

function long(a, b) = norm([b[0] - a[0], b[1] - a[1]]);

// what follows, with x running from a towards b
module along(a, b) translate(a) rotate(atan2(b[1] - a[1], b[0] - a[0])) children();

// Split pales of uneven width and height, nailed to two rails. `side` is 1 if the rails are on the left of the line.
module pales(path, side, tall, seed) for (i = [0 : len(path) - 2]) let(a = path[i], b = path[i + 1], run = long(a, b), count = round(run / GAP),
                                                                      rise = (b[2] - a[2]) / run, r = rands(0, 1, count * 4, seed + i)) along(a, b) material(PALE) {
  for (k = [0 : count - 1]) let(x = (k + 0.5) * run / count, w = 0.1 + 0.06 * r[k * 4], h = tall - 0.07 + 0.14 * r[k * 4 + 1])
    translate([x, 0, x * rise]) rotate([90, (r[k * 4 + 2] - 0.5) * 5, 0]) linear_extrude(0.025)
      polygon([[-w / 2, -0.15], [w / 2, -0.15], [w / 2, h - 0.05], [w * (r[k * 4 + 3] - 0.5) * 0.7, h], [-w / 2, h - 0.04]]);
  for (z = [0.3, 0.85]) bar([0, side * 0.03, z], [run, side * 0.03, z + run * rise], 0.07);
  posts = max(1, round(run / 2.6));
  for (k = [0 : posts]) translate([k * run / posts - 0.05, side * 0.1 - 0.05, k * run / posts * rise - 0.4]) cube([0.1, 0.1, 1.4]);
}

// a field gate with five bars, between two posts
module gate(a, b, high) let(run = long(a, b)) along(a, b) material(PALE) {
  for (x = [0, run]) translate([x - 0.07, -0.07, min(a[2], b[2]) - a[2] - 0.4]) cube([0.14, 0.14, high + 0.55]);
  for (k = [0 : 4]) let(z = [0.14, 0.36, 0.6, 0.86, high - 0.1][k]) translate([0.1, -0.02, z]) cube([run - 0.2, 0.035, k == 4 ? 0.12 : 0.085]);
  for (x = [0.1, run * 0.45, run - 0.19]) translate([x, 0.015, 0.1]) cube([0.09, 0.035, high - 0.08]);
  bar([run * 0.47, 0.04, high - 0.06], [run - 0.14, 0.04, 0.2], 0.06);
}

// The National Trust's sign by the gate, without its words
module sign() translate(SIGN) rotate(85) {
  material(PALE) translate([-0.05, 0, -0.4]) cube([0.1, 0.1, 2.9]);
  material("pale-blue-render") translate([0, -0.005, 0]) rotate([90, 0, 0]) linear_extrude(0.03) {
    translate([-0.31, 1.3]) square([0.62, 0.53]);
    translate([-0.3, 1.85]) square([0.6, 0.16]);
    translate([0, 2.14]) circle(0.25, $fn = 28);
  }
  // the oak leaves
  material("dark-green-paint") translate([0, -0.03, 0]) rotate([90, 0, 0]) linear_extrude(0.012) {
    for (p = [[0, 2.28, 0.045], [-0.055, 2.23, 0.035], [0.055, 2.23, 0.035], [-0.07, 2.17, 0.035], [0.07, 2.17, 0.035], [-0.1, 2.09, 0.04], [0.1, 2.09, 0.04],
              [-0.15, 2.12, 0.03], [0.15, 2.12, 0.03], [0, 2.2, 0.06], [0, 2.12, 0.05]]) translate([p[0], p[1]]) circle(p[2], $fn = 9);
    translate([-0.01, 2.02]) square([0.02, 0.12]);
  }
}

pales(FIELD, 1, 1.13, 11);
pales(TRACK, -1, 1.35, 41);
gate(FIELD_GATE[0], FIELD_GATE[1], 1.15);
gate(TRACK_GATE[0], TRACK_GATE[1], 1.2);
sign();
hedge(HEDGE, 1.5, 1.5, narrow = 0.2, round = 0.3);
