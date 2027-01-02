// The three storeys of shops on the left of the Tribunal. Lengths are in metres. The front faces minus y, on to the street, and
// zero is at the foot of its middle, 20 m above the sea. Heights, roofs and chimneys are from the laser survey of 2021. The
// two windows on the right are from photographs of the Tribunal, and the one on the left is a guess that it matches them.

use <openheritage-1.scad>

FRONT = "weathered-stone";
LEFT = -3.5;
RIGHT = 3.57;
CORNICE = 9.3;
BAYS = [-2.1, 0, 2.1];

// The bay windows upstairs: white sashes under a little lead roof.
module oriel(x) translate([x, 0, 4.4]) {
  bay(1.75, 0.5, 2.1, "white-paint", roof = "lead", rise = 0.28, foot = 0) translate([0, 0, 0.35])
    sash_window($wide - 0.16, 1.6, panes = [$wide > 0.9 ? 3 : 1, 2], depth = 0.05, sides = "white-paint");
}

openings() {
  material(FRONT) { box([LEFT, 0, -0.5], [RIGHT, 0.4, 9.9]); box([LEFT, 0.3, -0.5], [RIGHT, 13.5, 9.2]); }
  for (x = BAYS) translate([x, 0, 7.15]) sash_window(1.05, 1.45, panes = [3, 2], kind = "segmental", rise = 0.12, sides = FRONT, sill = FRONT);
  translate([-0.25, 0, 0.15]) opening("flat", 5.9, 2.85, depth = 0.5, fill = "dark-timber", sides = "dark-timber");
  for (x = [-2, 2], z = [1.5, 4.6]) translate([x, 13.5, z]) rotate(180) sash_window(1, 1.6, sides = "white-paint");
}
for (x = BAYS) oriel(x);
material(FRONT) {
  for (x = [LEFT, RIGHT - 0.4]) box([x, -0.14, -0.5], [x + 0.4, 0.1, CORNICE - 0.4]);
  for (s = [[0.1, -0.5], [0.22, -0.3], [0.34, -0.14]]) box([LEFT - 0.03, -s[0], CORNICE + s[1]], [RIGHT, 0.1, CORNICE + s[1] + 0.2]);
}
// The shopfront: its sign, its awning and the glass below.
material("cream-paint") box([-3.1, -0.16, 3.05], [2.9, 0.05, 3.95]);
material("dark-timber") { box([-3.2, -0.26, 3.95], [3, 0.05, 4.1]); box([-3.1, 0.2, -0.5], [2.7, 0.45, 0.6]); }
material("dark-blue-paint") hull() { box([-2.9, -0.1, 2.85], [2.6, 0, 3]); box([-2.9, -1.15, 2.3], [2.6, -1.1, 2.35]); }
material("window-glass") for (x = [-1.9, 1.2]) box([x - 0.95, 0.38, 0.62], [x + 0.95, 0.48, 2.7]);
// The brick gables that stand above the Tribunal, and the stone chimneys on them.
translate([0, 0.35, 0]) house([LEFT, 0], [RIGHT, 7.6], 9.75, 11.55, FRONT, "slate", along = "x", overhang = 0, base = 9);
for (x = [LEFT, RIGHT - 0.32]) material("old-red-brick") translate([x, 0, 0]) rotate([90, 0, 90]) linear_extrude(0.34)
  polygon([[0.9, 7], [0.9, 10.15], [4.1, 11.85], [7.9, 10], [7.9, 7]]);
material(FRONT) for (x = [LEFT - 0.02, RIGHT - 0.34]) for (s = [[[0.4, 9.95], [4.1, 11.87]], [[4.1, 11.87], [8, 9.95]]]) hull() for (e = s) box([x, e[0] - 0.05, e[1]], [x + 0.38, e[0] + 0.05, e[1] + 0.12]);
translate([RIGHT - 0.75, 4.25, 11]) chimney_stack([1.3, 0.6], 2.6, stone = FRONT, cap = "moulded", trim = FRONT, pots = 0);
// The longer, lower range behind, and the one beyond it.
translate([-0.3, 0, 0]) house([-3.1, 7.5], [3.4, 13.5], 9.25, 10.8, FRONT, "slate", along = "y", overhang = 0.02, base = 8);
openings() {
  house([-3.1, 13.4], [1.9, 20.9], 6.7, 8.45, "old-red-brick", "slate", along = "y", overhang = 0.05);
  for (y = [15.5, 18.7], z = [1.2, 4.2]) translate([1.9, y, z]) rotate(90) sash_window(0.95, 1.5, sides = "white-paint");
}
// The flagstones of the pavement reach the wall, and climb with the street.
material("paving") hull() for (e = [[-3.5, -0.2], [3.6, 0.1]]) box([e[0] - 0.01, -1.5, -0.6], [e[0], 0.05, e[1]]);
