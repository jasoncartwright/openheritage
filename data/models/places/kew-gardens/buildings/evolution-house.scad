// The Evolution House, or Davies Exploration House, beside the Temperate House. Lengths are in metres, and zero is the ground at its
// south-western corner. x runs across it and y along it. The line of the roof is from the highest of the laser points in each metre,
// because the rest went through the glass. The bars, the ends and the doors are a guess.

use <openheritage-1.scad>

WIDE = 15.5;
LONG = 28;
MIDDLE = WIDE / 2;
// half of the roof, from the ground: [how far from the middle, height]
ROOF = [[7.75, 0.5], [7.75, 4.1], [6.9, 6], [5.6, 7.65], [3.6, 8.4], [0.9, 9.15], [0.9, 9.9], [0, 10.15]];
FRAME = "aluminium";
BAY = 2.8;

module pane(a, b) {  // from one corner of the roof's line to the next, the whole length
  d = b - a;
  translate([a[0], 0, a[1]]) rotate([0, -atan2(d[1], d[0]), 0]) {
    material("glass") translate([0, 0, -0.03]) cube([norm(d), LONG, 0.03]);
    material(FRAME) {
      for (y = [0 : BAY / 4 : LONG]) translate([0, y - 0.025, 0.005]) cube([norm(d), 0.05, 0.05]);
      for (x = norm(d) > 1.6 ? [0, norm(d) / 2] : [0]) translate([x - 0.03, 0, 0.005]) cube([0.06, LONG, 0.06]);
    }
  }
}
for (s = [0, 1]) translate([MIDDLE, s * LONG, 0]) rotate(s * 180)
  for (i = [0 : len(ROOF) - 2]) pane([-ROOF[i][0], ROOF[i][1]], [-ROOF[i + 1][0], ROOF[i + 1][1]]);

// the arched frames inside, and the two ends
function line(k) = concat([for (p = ROOF) [-p[0] + k, p[1] - k]], [for (i = [len(ROOF) - 2 : -1 : 0]) [ROOF[i][0] - k, ROOF[i][1] - k]]);
for (y = [BAY : BAY * 2 : LONG - 1]) translate([MIDDLE, y, 0]) rotate([90, 0, 0]) material(FRAME) linear_extrude(0.12)
  difference() { polygon(line(0.08)); offset(delta = -0.22) polygon(line(0.08)); }
for (s = [0, 1]) translate([MIDDLE, s * LONG, 0]) rotate(s * 180) {
  material("glass") rotate([90, 0, 0]) linear_extrude(0.03) polygon(line(0.02));
  material(FRAME) translate([0, -0.03, 0]) rotate([90, 0, 0]) linear_extrude(0.06) intersection() {
    polygon(line(0));
    union() {
      for (x = [-7 : 1.4 : 7]) translate([x - 0.03, 0]) square([0.06, 11]);
      for (z = [2.6, 4.1, 6, 7.65, 9.1]) translate([-8, z]) square([16, 0.08]);
      for (x = [-1.4, 1.34]) translate([x, 0]) square([0.1, 2.6]);
    }
  }
}
// the low wall it stands on
material("weathered-concrete") difference() {
  translate([-0.05, -0.05, -0.8]) cube([WIDE + 0.1, LONG + 0.1, 1.3]);
  translate([0.15, 0.15, -1]) cube([WIDE - 0.3, LONG - 0.3, 2]);
  for (y = [-1, LONG - 1]) translate([MIDDLE - 1.3, y, 0]) cube([2.6, 2, 2]);
}
