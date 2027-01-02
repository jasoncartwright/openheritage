// The Weston Tower of 2018, which holds the stairs and the lift to the Abbey's galleries. Drawn on the same axes as the nave:
// x runs east, y north, and zero is the middle of the Abbey's crossing, 4.7 m above the sea.
use <openheritage-1.scad>

MIDDLE = [21.9, -24.6];  // from OpenStreetMap, as are the star of its plan and its height
SIDE = 6.55;             // of each of the two squares that make the star
ROOF = 20.6;
TIP = 23.2;

module star(side) { square(side, center = true); rotate(45) square(side, center = true); }

// the corners of the star, and the middles of its short walls
POINTS = [for (i = [0:7]) let (a = i * 45 + 45) SIDE / sqrt(2) * [cos(a), sin(a)]];
IN = SIDE / 2 / cos(22.5);
NOTCHES = [for (i = [0:7]) let (a = i * 45 + 67.5) IN * [cos(a), sin(a)]];
WALLS = [for (i = [0:7]) each [[POINTS[i], NOTCHES[i]], [NOTCHES[i], POINTS[(i + 1) % 8]]]];

translate(MIDDLE) rotate(-8) {
  material("window-glass") translate([0, 0, -1.2]) linear_extrude(18.4) star(SIDE - 0.3);
  material("black-iron") {
    for (p = POINTS) translate(p) { translate([0, 0, -1.2]) cylinder(h = 18.3, r = 0.17, $fn = 8); for (z = [0:0.6:16.4]) translate([0, 0, z]) rotate(z * 75) cylinder(h = 0.12, r = 0.24, $fn = 5); }
    for (w = WALLS) stand(w[1], w[0]) let (long = norm(w[0] - w[1])) {
      for (x = [0.1, long * 0.5]) box([x - 0.05, 0.05, -1.2], [x + 0.05, 0.2, 17]);
      for (z = [-0.3, 2.6, 5.5, 8.4, 11.3, 14.2]) box([0, 0.03, z], [long, 0.2, z + 0.14]);
    }
  }
  // the zigzag parapet, in lead
  material("lead") {
    translate([0, 0, 17]) linear_extrude(0.35) star(SIDE + 0.25);
    for (w = WALLS) stand(w[1], w[0]) let (long = norm(w[0] - w[1])) { box([0, -0.02, 17.2], [long, 0.18, 18.6]); box([long * 0.25, -0.02, 18.5], [long * 0.8, 0.18, 19.5]); }
    for (p = POINTS) translate(p) { translate([0, 0, 17]) cylinder(h = 3.1, r = 0.28, $fn = 8); translate([0, 0, 20]) cylinder(h = 0.3, r = 0.42, $fn = 8); }
  }
  material("aluminium") translate([0, 0, 17.3]) cylinder(h = TIP - 17.3, r1 = SIDE * 0.47, r2 = 0.05, $fn = 8);
  material("timber") cylinder(h = 16.5, r = 1.6, $fn = 12);
}
