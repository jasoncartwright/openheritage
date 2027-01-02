// The white building on the right of the Tribunal, with the Shopping Arcade below. Lengths are in metres. The front faces minus
// y, on to the street, and zero is at the foot of its middle, 20 m above the sea. Heights and roofs are from the laser survey of
// 2021, and the three windows and the skylights from the aerial photograph of 2009. The shopfront and the window on the left are
// from photographs of the Tribunal, and the rest of the front is a guess that it goes on in the same way.

use <openheritage-1.scad>

WHITE = "white-render";
PAINT = "white-paint";
SHOP = "black-iron";
LEFT = -4.85;
RIGHT = 4.75;
TOP = 9.3;
WINDOWS = [-3.05, 0.1, 3.1];

openings() {
  material(WHITE) { box([LEFT, 0, -0.5], [RIGHT, 0.4, TOP - 0.1]); box([LEFT, 0.3, -0.5], [RIGHT, 9, 8.2]); }
  for (x = WINDOWS) translate([x, 0, 5.2]) sash_window(1.15, 1.85, panes = [3, 2], sides = PAINT, sill = PAINT);
  for (x = [-3.2, 0, 3.2]) translate([x, 9, 4.6]) rotate(180) sash_window(1, 1.6, sides = "white-paint");
}
material(PAINT) {
  for (x = WINDOWS) {
    box([x - 0.85, -0.28, 7.28], [x + 0.85, 0.05, 7.4]);
    for (s = [-1, 1]) { hull() { box([x + s * 0.7 - 0.07, -0.22, 7.2], [x + s * 0.7 + 0.07, 0, 7.28]); box([x + s * 0.7 - 0.05, -0.05, 6.85], [x + s * 0.7 + 0.05, 0, 6.9]); } box([x + s * 0.66 - 0.08, -0.04, 5.2], [x + s * 0.66 + 0.08, 0.02, 7.2]); }
  }
  for (s = [[0.08, 8.2], [0.2, 8.32], [0.3, 8.44]]) box([LEFT, -s[0], s[1]], [RIGHT, 0.1, s[1] + 0.13]);
  box([LEFT, -0.08, TOP - 0.15], [RIGHT, 0.45, TOP]);
}
// The black shopfront, with its cornice and round-headed windows.
openings() {
  material(SHOP) box([LEFT + 0.05, -0.15, -0.5], [RIGHT - 0.05, 0.05, 4.1]);
  for (x = [-2.95, 2.95]) translate([x, -0.15, 1.45]) opening("segmental", 2.1, 2.1, depth = 0.13, fill = "window-glass", sides = SHOP, rise = 0.35);
  translate([0, -0.15, 0.78]) opening("flat", 1.7, 2.4, depth = 0.13, fill = "window-glass", sides = SHOP);
}
material(SHOP) {
  for (s = [[0.28, 4.05], [0.42, 4.17]]) box([LEFT, -s[0], s[1]], [RIGHT, 0.05, s[1] + 0.13]);
  for (x = [LEFT + 0.05, -1.45, 1.1, RIGHT - 0.4]) box([x, -0.24, -0.5], [x + 0.35, 0.05, 3.5]);
}
// The sign that hangs from a bracket, in the shape of a shield.
material("black-iron") {
  bar([-4.3, 0, 6.65], [-4.3, -0.75, 6.65], 0.04);
  translate([-4.3, -0.5, 0]) rotate(90) slab(0.02, 0.02) polygon([[-0.24, 6.55], [0.24, 6.55], [0.24, 6.1], [0, 5.7], [-0.24, 6.1]]);
}
// The roof along the street, behind its parapet, which is flat at the back.
material("slate") translate([LEFT, 0, 0]) rotate([90, 0, 90]) linear_extrude(RIGHT - LEFT)
  polygon([[0.3, 8], [0.3, 8.25], [1.4, 8.3], [4.5, 10.7], [6.3, 9.95], [8.3, 9.9], [9.15, 8], [9.15, 7.8]]);
material("window-glass") for (x = [-2.6, 0.3]) hull() { box([x - 0.9, 4.75, 10.66], [x + 0.9, 4.8, 10.7]); box([x - 0.9, 7.1, 9.98], [x + 0.9, 7.15, 10.02]); }
// The ranges behind: a lean-to against the Tribunal, and a long one on the right.
lean_to([-5.1, 8.9], [-0.6, 13.2], 3.7, 5.9, WHITE, "slate", up = "-x");
openings() {
  house([1.1, 8.9], [4.8, 20], 6.5, 7.7, "old-red-brick", "clay-tile", along = "y", overhang = 0.05);
  for (y = [13, 16.5], z = [1.9, 4.5]) translate([1.1, y, z]) rotate(-90) sash_window(0.95, 1.4, sides = "white-paint");
}
translate([-4.45, 5, 10]) chimney_stack([0.85, 1.75], 2.75, stone = "old-red-brick", pots = 3);
// The flagstones of the pavement reach the wall, and climb with the street.
material("paving") hull() for (e = [[-4.94, 0.48], [4.76, 1.02]]) box([e[0] - 0.01, -1.5, -0.6], [e[0], 0.05, e[1]]);
