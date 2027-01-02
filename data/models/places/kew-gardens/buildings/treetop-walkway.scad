// The Treetop Walkway. Lengths are in metres, and zero is the ground in the wood, 7 m above sea level. x is east and y is north.
// The corners of the ring, the height of its deck and that of its rail are fitted to the laser points, which agree to a few
// centimetres all the way round. The shapes of the pylons, platforms and lattice are from photographs.

use <openheritage-1.scad>

DECK = 17.85;
RAIL = 1.25;              // above the deck
WIDE = 1.9;
PLATFORM = 2.35;          // from the middle of a round platform to its rail
FORK = 12.2;              // where a pylon parts into three arms
PYLON = "rail";
RUST = "rail";            // weathering steel in the shade. The broad faces of the pylons are a brighter orange
// The corners. Ten of them are round platforms, joined by twelve lengths of walkway, as the architects say. The fourth is a joint
// in a straight run with a pylon under it and no platform, and the first and last are the landing at the stairs and lift
RING = [[-27.8, -9.1], [-19.84, 5.94], [-9.62, 15.62], [4.6, 20.9], [18.84, 26.15], [33.94, 28.37], [38.65, 14.14], [32.65, 0.46],
  [19.88, -5.53], [9.37, -15.71], [-4.05, -24.6], [-18.85, -25.97], [-26.25, -14.49]];
LIFT = [-23.9, -10.6];    // and its top, 22 m up
STAIRS = [-31.6, -11.6];

N = len(RING);
function round_one(i) = i != 0 && i != 3 && i != N - 1;

module stick(a, b, w) { bar(a, b, w); }

// The sides of a path between two points: two rails and a lattice that never repeats evenly
module span(a, b, from, to) {
  d = b - a;
  l = norm(d) - from - to;
  translate([a[0], a[1], DECK]) rotate(atan2(d[1], d[0])) translate([from, 0, 0]) {
    material("cladding") translate([0, -WIDE / 2, -0.06]) cube([l, WIDE, 0.07]);
    material(RUST) {
      for (s = [-1, 1]) translate([0, s * WIDE / 2, 0]) {
        translate([0, -0.06, -0.3]) cube([l, 0.12, 0.16]);
        translate([0, -0.06, RAIL - 0.08]) cube([l, 0.12, 0.1]);
        rotate([90, 0, 0]) linear_extrude(0.05, center = true) for (i = [0 : 2 : 10]) let (x = l * i / 12, lean = [1.5, 2.6, 0.9, 2.2, 1.3, 2.9][i / 2]) {
          polygon([[x, -0.2], [x + 0.09, -0.2], [min(l, x + lean) + 0.09, RAIL], [min(l, x + lean), RAIL]]);
          polygon([[min(l, x + lean * 0.8), -0.2], [min(l, x + lean * 0.8) + 0.09, -0.2], [x + 0.35, RAIL], [x + 0.26, RAIL]]);
        }
      }
      for (i = [0 : 5]) let (x = l * (i + 0.5) / 6) translate([x, 0, -0.25]) rotate(i % 2 ? 28 : -28) cube([0.09, WIDE / cos(28), 0.1], center = true);
    }
  }
}
module platform(p) translate([p[0], p[1], DECK]) {
  material("cladding") translate([0, 0, -0.06]) cylinder(r = PLATFORM - 0.05, h = 0.07, $fn = 20);
  material(RUST) {
    for (z = [-0.34, RAIL - 0.08]) translate([0, 0, z]) difference() {
      cylinder(r = PLATFORM + 0.06, h = z < 0 ? 0.28 : 0.1, $fn = 20);
      translate([0, 0, -0.1]) cylinder(r = PLATFORM - 0.07, h = 0.5, $fn = 20);
    }
    for (a = [0 : 30 : 330]) stick([PLATFORM * cos(a), PLATFORM * sin(a), -0.1], [PLATFORM * cos(a + (a % 60 ? 24 : 4)), PLATFORM * sin(a + (a % 60 ? 24 : 4)), RAIL], 0.07);
    for (a = [0, 60, 120]) rotate(a) translate([0, 0, -0.2]) cube([2 * PLATFORM, 0.08, 0.1], center = true);
  }
}
module three(r, z) translate([0, 0, z]) cylinder(r = r, h = 0.05, $fn = 3);
module pylon(p, i) translate([p[0], p[1], 0]) rotate(i * 47) material(PYLON) {
  hull() { three(0.85, -0.8); three(0.52, FORK); }
  for (a = [0, 120, 240]) rotate(a) hull() {
    translate([0.12, 0, FORK - 0.2]) cylinder(r = 0.36, h = 0.05, $fn = 3);
    translate([PLATFORM - 0.35, 0, DECK - 0.35]) cylinder(r = 0.2, h = 0.05, $fn = 3);
  }
}

// Where two lengths meet without a platform: the deck and the rails are joined round the bend
module joint(before, p, after) let (a = (p - before) / norm(p - before), b = (after - p) / norm(after - p)) translate([p[0], p[1], DECK]) {
  material("cladding") translate([0, 0, -0.06]) cylinder(r = WIDE / 2, h = 0.068, $fn = 20);
  material(RUST) for (s = [-1, 1], z = [-0.22, RAIL - 0.03]) stick([-a[1] * s * WIDE / 2, a[0] * s * WIDE / 2, z], [-b[1] * s * WIDE / 2, b[0] * s * WIDE / 2, z], 0.11);
}

for (i = [0 : N - 1]) {
  if (!round_one(i)) joint(RING[(i + N - 1) % N], RING[i], RING[(i + 1) % N]);
  span(RING[i], RING[(i + 1) % N], round_one(i) ? PLATFORM - 0.15 : 0, round_one((i + 1) % N) ? PLATFORM - 0.15 : 0);
  if (round_one(i)) platform(RING[i]);
  if (i != 0 && i != N - 1) pylon(RING[i], i);
}

// The lift, a tower of grey steel and glass inside the ring, with a short bridge to the walkway
module lift() translate([LIFT[0], LIFT[1], 0]) {
  w = 1.35;
  top = 22;
  material("grey-paint") {
    for (x = [-w, w], y = [-w, w]) translate([x - 0.12, y - 0.12, -0.5]) cube([0.24, 0.24, top + 0.5]);
    for (z = [0 : 2.2 : top]) for (r = [0 : 90 : 270]) rotate(r) {
      translate([-w, -w - 0.06, z - 0.1]) cube([2 * w, 0.12, 0.16]);
      if (z < top - 1) stick([-w, -w, z], [w, -w, z + 2.2], 0.09);
    }
    translate([-0.9, -0.9, DECK - 0.1]) cube([1.8, 1.8, 2.4]);
  }
  for (r = [0 : 90 : 270]) rotate(r) material("glass") translate([-w, -w - 0.16, 0.1]) cube([2 * w, 0.03, top]);
}
lift();
// The two tall fins that held the lift of 2008. The glass tower was built beside them later, and they still stand between it and the
// walkway. One laser point lies near the top of each. How far apart they are, and the bars between them, are from photographs
module fins() translate([-25.73, -9.85, 0]) material(RUST) {
  for (s = [-1, 1]) scale([1, s, 1]) hull() {
    translate([-0.28, 1.25, -0.5]) cube([0.56, 0.6, 21.5]);
    translate([-0.05, 1.25, 22]) cube([0.1, 0.06, 0.15]);
  }
  for (z = [2.4, 3.8, 5.4, 7.4, 11, 17.2]) translate([-0.1, -1.3, z]) cube([0.2, 2.6, 0.3]);
}
fins();
// The stairs, 108 steps in six flights that run back and forth between round landings, in the same steel as the walkway.
// Where they stand is measured. How many flights there are is a guess from the length that the survey shows
module stairs() translate([STAIRS[0], STAIRS[1], 0]) rotate(-10) {
  long = 4.6;
  wide = 1.15;
  flights = 6;
  rise = DECK / flights;
  for (f = [0 : flights - 1]) translate([0, 0, f * rise]) rotate(f % 2 * 180) translate([0.12, -long / 2, 0]) {
    material(RUST) {
      for (k = [0 : 17]) translate([0, k * long / 18, (k + 1) * rise / 18 - 0.06]) cube([wide, long / 18 + 0.04, 0.05]);
      for (x = [0, wide]) {
        stick([x, 0, -0.12], [x, long, rise - 0.12], 0.2);
        stick([x, 0, 1.05], [x, long, rise + 1.05], 0.08);
        for (k = [0 : 4]) stick([x, k * long / 5, k * rise / 5], [x, (k + 1) * long / 5, (k + 0.6) * rise / 5 + 1.05], 0.05);
      }
    }
    if (f < flights - 1) translate([-0.12, long, rise]) {
      r = wide + 0.2;
      material("cladding") intersection() { translate([0, 0, -0.06]) cylinder(r = r, h = 0.06, $fn = 20); translate([-3, 0, -1]) cube([6, 3, 2]); }
      material(RUST) for (z = [-0.34, 1]) translate([0, 0, z]) intersection() {
        difference() { cylinder(r = r + 0.06, h = z < 0 ? 0.28 : 0.1, $fn = 20); translate([0, 0, -1]) cylinder(r = r - 0.06, h = 3, $fn = 20); }
        translate([-3, 0, -2]) cube([6, 3, 4]);
      }
      material(RUST) for (a = [0 : 30 : 150]) stick([r * cos(a), r * sin(a), -0.1], [r * cos(a + 25), r * sin(a + 25), 1.05], 0.06);
    }
  }
  // two broad leaning columns carry them
  for (s = [-1, 1]) material(PYLON) hull() { translate([0, s * 3, -0.5]) cube([0.7, 0.9, 0.1], center = true); translate([0, s * 1.9, DECK - 0.4]) cube([0.45, 0.5, 0.1], center = true); }
}
stairs();
// Short bridges from the lift and the stairs
module link(a, b) let (d = b - a) translate([a[0], a[1], DECK]) rotate(atan2(d[1], d[0])) {
  material("cladding") translate([0, -0.8, -0.1]) cube([norm(d), 1.6, 0.1]);
  material(RUST) for (s = [-1, 1]) { translate([0, s * 0.8 - 0.04, RAIL - 0.08]) cube([norm(d), 0.08, 0.08]); for (k = [0 : 4]) translate([k * norm(d) / 4 - 0.02, s * 0.8 - 0.03, 0]) cube([0.05, 0.05, RAIL]); translate([0, s * 0.8 - 0.05, -0.3]) cube([norm(d), 0.1, 0.25]); }
}
link([-27, -10], [-25.3, -10]);      // between the fins
// from the round landing at the top of the stairs, where the sixth flight ends
translate([-32.7, -13.75, DECK]) {
  material("cladding") translate([0, 0, -0.06]) cylinder(r = 1.15, h = 0.07, $fn = 20);
  material(RUST) difference() {
    translate([0, 0, -0.3]) cylinder(r = 1.2, h = RAIL + 0.3, $fn = 20);
    translate([0, 0, -0.35]) cylinder(r = 1.12, h = RAIL + 0.5, $fn = 20);
    rotate(18) translate([0, -0.75, -0.02]) cube([2, 1.5, 3]);
    translate([-0.9, 0, -0.02]) cube([1.8, 2, 3]);
  }
}
link([-31.65, -13.4], [-27, -11.9]);
