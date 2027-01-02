// The hedges, huts and seats of the Wilderness. Lengths are in metres, and zero is the grass in the middle of its clearing.
// The axes are those of the house: x runs east along it, and y north. OpenStreetMap's hedges are 5 metres out of place, so
// each corner was fitted to the laser points of 2018 to 2023, which show every hedge. The third number is the ground there.

use <openheritage-1.scad>

HIGH = 1.5;  WIDE = 1.15;      // measured
HORNBEAM = "hedge";
HUTS = [[-64.5, 15.8, -0.05], [-64.5, -15.7, 0.35], [64.5, 16, -0.1], [64.5, -15.8, 0.1]];   // measured
TUBS = 8;

COMPARTMENTS = [
  [[-65.2, 36.0, -0.37], [-5.5, 35.6, -0.3], [-5.4, 29.2, -0.27], [-16.9, 28.0, -0.29], [-28.1, 25.0, -0.24], [-36.1, 21.8, -0.18]],  // a-nw
  [[65.1, 35.7, -0.37], [5.1, 35.7, -0.37], [5.0, 29.0, -0.34], [17.0, 28.3, -0.34], [28.4, 26.2, -0.25], [37.1, 22.7, -0.25]],  // a-ne
  [[-65.1, -35.9, 0.56], [-5.2, -35.5, 0.66], [-5.2, -28.4, 0.59], [-16.8, -26.7, 0.51], [-27.6, -23.2, 0.48], [-35.8, -21.2, 0.41]],  // a-sw
  [[64.6, -35.8, 0.56], [5.4, -35.8, 0.7], [5.3, -28.7, 0.61], [17.0, -27.2, 0.54], [27.8, -24.3, 0.52], [35.8, -21.3, 0.38]],  // a-se
  [[-73.5, 33.5, -0.25], [-42.0, 17.8, -0.14], [-46.9, 12.0, -0.08], [-49.5, 3.2, 0.11], [-73.9, 2.9, 0.09]],  // b-nw
  [[73.2, 33.6, -0.32], [42.6, 17.9, -0.24], [46.8, 12.0, -0.26], [49.4, 2.8, -0.18], [73.4, 2.9, -0.03]],  // b-ne
  [[-74.0, -33.1, 0.6], [-41.9, -17.6, 0.43], [-46.5, -11.5, 0.23], [-49.5, -2.6, 0.22], [-73.9, -2.3, 0.2]],  // b-sw
  [[73.6, -33.3, 0.56], [42.5, -17.6, 0.24], [46.9, -12.1, 0.12], [49.0, -3.5, -0.04], [73.6, -2.9, 0.0]],  // b-se
  [[-5.5, 23.8, -0.18], [-17.9, 22.4, -0.24], [-29.6, 18.7, -0.17], [-10.3, 8.8, -0.05], [-5.2, 12.3, -0.06]],  // c-nw
  [[5.1, 23.8, -0.23], [18.3, 22.9, -0.19], [31.1, 19.5, -0.16], [10.4, 8.7, -0.13], [5.1, 12.2, -0.1]],  // c-ne
  [[-5.4, -24.0, 0.5], [-17.8, -21.8, 0.5], [-28.4, -17.8, 0.38], [-10.3, -8.8, 0.29], [-5.1, -12.3, 0.3]],  // c-sw
  [[5.4, -24.1, 0.48], [17.8, -21.7, 0.48], [28.8, -17.9, 0.33], [10.3, -8.6, 0.25], [5.4, -12.3, 0.31]],  // c-se
  [[-35.8, 14.6, -0.01], [-12.5, 2.8, 0.0], [-44.2, 3.2, 0.12], [-41.5, 9.9, 0.03]],  // d-nw
  [[36.0, 14.7, -0.12], [12.6, 2.5, -0.1], [44.1, 2.9, -0.11], [41.3, 9.8, -0.2]],  // d-ne
  [[-35.5, -14.1, 0.32], [-12.3, -2.6, 0.12], [-44.1, -2.8, 0.18], [-41.0, -9.3, 0.25]],  // d-sw
  [[34.9, -13.8, 0.15], [12.6, -2.8, 0.03], [43.8, -3.5, 0.01], [40.2, -8.4, 0.11]],  // d-se
];

part("hedges") for (c = COMPARTMENTS) hedge(c, WIDE, HIGH, closed = true, plant = HORNBEAM, narrow = 0.06);

// A small round hut of white boards under a cone of shingles with a ball on top, facing the clearing
module hut() {
  R = 0.95;  E = 1.95;
  material("white-paint") difference() {
    translate([0, 0, -0.3]) cylinder(r = R, h = E + 0.3, $fn = 16);
    translate([0, 0, 0.1]) cylinder(r = R - 0.08, h = E - 0.3, $fn = 16);
    translate([0, -R, 0.1]) rotate([90, 0, 0]) translate([0, 0, -0.5]) linear_extrude(1) arch("round", 0.85, 1.7);
  }
  material("white-paint") for (a = [0 : 22.5 : 337.5]) if (abs(a - 270) > 30) rotate(a) translate([R * 0.985, 0, 0]) box([-0.02, -0.025, 0], [0.025, 0.025, E]);
  material("dark-timber") translate([0, 0.35, 0.1]) box([-0.7, 0, 0.3], [0.7, 0.45, 0.4]);
  material("stone-slate") { translate([0, 0, E - 0.05]) cylinder(r1 = R + 0.22, r2 = 0.1, h = 1.0, $fn = 16); }
  material("white-paint") translate([0, 0, E + 0.9]) { cylinder(r = 0.07, h = 0.12, $fn = 8); translate([0, 0, 0.2]) sphere(r = 0.13, $fn = 10); }
}
part("huts") for (h = HUTS) translate([h[0], h[1], h[2]]) rotate(atan2(-h[1], -h[0]) + 90) hut();

// White tubs of clipped evergreens, and white seats with high backs, round the clearing
part("clearing") for (i = [0 : TUBS - 1]) rotate(22.5 + i * 45) translate([11.2, 0, 0]) {
  material("white-paint") box([-0.3, -0.3, -0.2], [0.3, 0.3, 0.6]);
  translate([0, 0, 0.5]) clipped_ball(0.32, stem = 0.95, plant = "hedge", sides = 10);
  translate([0.4, 2.0, 0]) rotate(-90) material("white-paint") { box([-0.35, -0.45, 0.4], [0.35, 0, 0.46]); box([-0.35, -0.03, 0.4], [0.35, 0.03, 1.25]); translate([0, 0.03, 1.25]) rotate([90, 0, 0]) linear_extrude(0.06) intersection() { circle(r = 0.35, $fn = 16); translate([-1, 0]) square([2, 1]); } for (s = [-0.31, 0.31], y = [-0.4, -0.05]) box([s - 0.04, y - 0.02, -0.2], [s + 0.04, y + 0.06, 0.45]); }
}
