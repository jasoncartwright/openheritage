use <openheritage-1.scad>

// The white building at the car park, seen from it. x runs along the front from its low end to its high end, and the front
// faces minus y. The plan is from OpenStreetMap, and heights are judged from photographs, against a person in the doorway.
LONG = 18.8;
DEEP = 9.2;
OVER = 1.5;               // and over the gable at the high end
function t(x) = x / LONG;
function ridge(x) = 4.4 + 1.9 * pow(max(t(x), 0), 2);
function eaves(x) = 2.15 + 0.5 * t(x);
function steep(x) = (ridge(x) - eaves(x)) / (DEEP / 2);
N = 10;

module section(x, top = 0) polygon([[0, -0.6], [DEEP, -0.6], [DEEP, eaves(x) + top], [DEEP / 2, ridge(x) + top], [0, eaves(x) + top]]);
module slice(x) translate([x, 0, 0]) rotate([90, 0, 90]) linear_extrude(0.01) children();
module roof_at(x, lift, thick, out = 0.45) let (s = steep(x)) polygon([[-out, eaves(x) - s * out + lift], [DEEP / 2, ridge(x) + lift], [DEEP + out, eaves(x) - s * out + lift],
  [DEEP + out, eaves(x) - s * out + lift + thick], [DEEP / 2, ridge(x) + lift + thick], [-out, eaves(x) - s * out + lift + thick]]);

WALL = [0.5, LONG - 1.4];
difference() {
  material("white-render") for (i = [0 : N - 1]) let (a = WALL[0] + (WALL[1] - WALL[0]) * i / N, b = WALL[0] + (WALL[1] - WALL[0]) * (i + 1) / N) hull() { slice(a) section(a); slice(b) section(b); }
  // the way in, which goes right through
  material("shadow") box([6.5, -1, 0], [9.1, DEEP + 1, 2.25]);
}
// the curved roof, in strips, each half by itself
for (half = [0, 1], i = [0 : N - 1]) let (a = -0.3 + (LONG + 0.4) * i / N, b = -0.3 + (LONG + 0.4) * (i + 1) / N) intersection() {
  union() {
    material("slate") hull() { slice(a) intersection() { roof_at(a, 0.12, 0.1); translate([half * DEEP / 2 - (1 - half) * 2, 0]) square([DEEP / 2 + 2, 9]); } slice(b) intersection() { roof_at(b, 0.12, 0.1); translate([half * DEEP / 2 - (1 - half) * 2, 0]) square([DEEP / 2 + 2, 9]); } }
    material("dark-red-paint") hull() { slice(a) intersection() { roof_at(a, 0, 0.14, 0.4); translate([half * DEEP / 2 - (1 - half) * 2, 0]) square([DEEP / 2 + 2, 9]); } slice(b) intersection() { roof_at(b, 0, 0.14, 0.4); translate([half * DEEP / 2 - (1 - half) * 2, 0]) square([DEEP / 2 + 2, 9]); } }
  }
}
// lead along the ridge, the flue, and the lights in the roof
material("lead") for (i = [0 : N - 1]) let (a = -0.3 + (LONG + 0.4) * i / N, b = -0.3 + (LONG + 0.4) * (i + 1) / N) bar([a, DEEP / 2, ridge(a) + 0.24], [b, DEEP / 2, ridge(b) + 0.24], 0.14);
material("aluminium") { translate([13.2, DEEP / 2 - 0.5, 5]) cylinder(r = 0.11, h = 1.4, $fn = 12); translate([13.2, DEEP / 2 - 0.5, 6.35]) cylinder(r = 0.17, h = 0.14, $fn = 12); }
translate([8.3, DEEP / 2 - 1.5, ridge(8.3) - 1.5 * steep(8.3) + 0.24]) rotate([atan(steep(8.3)), 0, 0]) { material("white-paint") box([-1.6, -1.1, 0], [1.6, 0.9, 0.06]); material("window-glass") for (i = [0 : 3]) box([-1.5 + i * 0.77, -1, 0.03], [-0.82 + i * 0.77, 0.8, 0.09]); }
// what is in the front wall: small high windows, two pairs of green shutters
material("dark-timber") { for (x = [2.1, 4.6]) box([x, -0.04, 1.55], [x + 1, 0.05, 1.98]); box([6.3, -0.08, 2.2], [9.3, 0.2, 2.42]); box([10, -0.06, 2], [11.7, 0.1, 2.16]); box([14, -0.06, 2.1], [16.1, 0.1, 2.24]); }
material("dark-green-paint") { box([10.2, -0.05, 0.85], [11.5, 0.05, 2]); box([14.2, -0.05, 0.25], [15.9, 0.05, 2.1]); }
material("iron") for (x = [1.4, 13.5]) translate([x, -0.08, 0]) cylinder(r = 0.05, h = 2.1, $fn = 8);
// the high gable, with green doors and the ends of its roof timbers
translate([WALL[1], 0, 0]) {
  material("green-paint") box([-0.05, 2.9, 0], [0.06, 5.7, 2.25]);
  material("shadow") box([-0.05, 4.28, 0], [0.065, 4.32, 2.25]);
  material("dark-red-paint") box([-0.05, 2.7, 2.25], [0.09, 5.9, 2.42]);
  material("timber") for (y = [1, DEEP / 2, DEEP - 1]) translate([0, y, (y == DEEP / 2 ? 5.75 : 3.15)]) rotate([0, 90, 0]) cylinder(r = 0.1, h = OVER - 0.1, $fn = 8);
}
