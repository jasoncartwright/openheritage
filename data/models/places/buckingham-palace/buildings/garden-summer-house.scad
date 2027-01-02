// William Kent's summer house: an open front with four carved figures under a low pediment, and glazed ends.
// The width and the height of the roof are from the laser survey. -y looks across the path to the lawn.
use <openheritage-1.scad>

w = 4.1;      // along the front, as on OpenStreetMap
d = 2.3;
floor = 0.42;
eaves = 2.5;
ridge = 3.2;  // of the pediment

material("york-stone") {
  box([-w / 2 - 0.3, -d / 2 - 0.35, -0.5], [w / 2 + 0.3, d / 2 + 0.3, floor]);
  for (i = [1:3]) box([-1.35, -d / 2 - 0.35 - i * 0.34, -0.5], [1.35, -d / 2 - 0.3, floor - i * 0.105]);
}
material("white-paint") {
  // Low panelled walls beside the way in, and the solid back
  for (s = [-1, 1]) box([s < 0 ? -w / 2 : 0.85, -d / 2, floor - 0.02], [s < 0 ? -0.85 : w / 2, -d / 2 + 0.5, floor + 0.45]);
  for (s = [-1, 1]) translate([s * (w / 2 - 0.08), 0, 0]) {
    box([-0.08, -d / 2, floor], [0.08, d / 2, floor + 0.55]);
    for (y = [-d / 2 + 0.06, d / 2 - 0.06]) box([-0.08, y - 0.06, floor], [0.08, y + 0.06, eaves]);
    for (i = [1:4]) box([-0.025, -d / 2 + i * d / 5 - 0.02, floor + 0.55], [0.025, -d / 2 + i * d / 5 + 0.02, eaves]);
    for (i = [1:3]) box([-0.025, -d / 2, floor + 0.55 + i * 0.38 - 0.02], [0.025, d / 2, floor + 0.55 + i * 0.38 + 0.02]);
  }
  box([-w / 2, d / 2 - 0.12, floor], [w / 2, d / 2, eaves]);
  box([-w / 2 - 0.05, -d / 2 - 0.05, eaves - 0.3], [w / 2 + 0.05, d / 2 + 0.05, eaves]);
  box([-w / 2 - 0.16, -d / 2 - 0.16, eaves], [w / 2 + 0.16, d / 2 + 0.1, eaves + 0.1]);
  // Each figure ends in a tapering post
  for (x = [-1.84, -1.02, 1.02, 1.84]) translate([x, -d / 2 + 0.2, floor + 0.45]) {
    hull() { box([-0.09, -0.09, 0], [0.09, 0.09, 0.04]); box([-0.15, -0.12, 0.68], [0.15, 0.12, 0.72]); }
    hull() { translate([0, 0, 0.78]) scale([0.16, 0.13, 0.14]) sphere(1, $fn = 10); translate([0, 0, 1.1]) scale([0.21, 0.14, 0.12]) sphere(1, $fn = 10); }
    translate([0, -0.02, 1.33]) scale([0.095, 0.11, 0.13]) sphere(1, $fn = 10);
    for (s = [-1, 1]) { bar([s * 0.2, 0, 1.13], [s * 0.2, -0.1, 0.88], 0.08); bar([s * 0.2, -0.1, 0.88], [0, -0.17, 0.98], 0.07); }
    box([-0.15, -0.15, 1.43], [0.15, 0.15, 1.8]);
  }
  translate([0, -d / 2 - 0.1, eaves + 0.1]) pediment(2.9, 0.5, stone = "white-paint", field = "white-paint");
  box([-1.6, d / 2 - 0.75, floor + 0.38], [1.6, d / 2 - 0.15, floor + 0.44]);
}
material("window-glass") for (s = [-1, 1]) translate([s * (w / 2 - 0.08), 0, 0]) box([-0.008, -d / 2, floor + 0.55], [0.008, d / 2, eaves - 0.3]);
material("slate") {
  polyhedron([[-w / 2 - 0.2, -d / 2 - 0.2, eaves + 0.1], [w / 2 + 0.2, -d / 2 - 0.2, eaves + 0.1], [w / 2 + 0.2, d / 2 + 0.15, eaves + 0.1],
    [-w / 2 - 0.2, d / 2 + 0.15, eaves + 0.1], [-w / 2 + 0.9, 0, eaves + 0.55], [w / 2 - 0.9, 0, eaves + 0.55]],
    [[0, 1, 2, 3], [0, 4, 5, 1], [1, 5, 2], [2, 5, 4, 3], [3, 4, 0]]);
  translate([0, -d / 2 - 0.12, 0]) rotate([-90, 0, 0]) linear_extrude(d / 2 + 0.12)
    polygon([[-1.55, -eaves - 0.12], [0, -ridge], [1.55, -eaves - 0.12], [1.5, -eaves - 0.05], [0, -ridge + 0.1], [-1.5, -eaves - 0.05]]);
}
