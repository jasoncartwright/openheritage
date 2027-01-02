// The river gates of Ham House and the railings beside them. Lengths are in metres, and zero is the road between the gatepiers.
// The axes are those of the house: x runs east along it, and y north towards the river.
// The piers, the line of the railings and all heights are from the laser points, and the rest from photographs.

use <openheritage-1.scad>

PIERS = [-3.45, 3.45];     // the middle of each gatepier
WIDE = 1.34;  CAP = 5.15;   // their size, and the top of the stone cap
VASE = 1.2;
WEST = -81.5;  EAST = 81.5;     // where the railings end
RAIL = 1.3;                // the top of the railings over the road
LOW = -2.5;                // the foot of the wall, in the ditch outside
STONE = "stained-grey-stone";
PALE = "portland-stone";     // the piers of the railings are paler than those of the gates

module gatepier() {
  material(STONE) {
    box([-WIDE / 2 - 0.12, -WIDE / 2 - 0.12, -0.6], [WIDE / 2 + 0.12, WIDE / 2 + 0.12, 0.5]);
    // broad and narrow courses by turns
    for (i = [0 : 7]) let (w = WIDE / 2 - (i % 2 ? 0.05 : 0)) box([-w, -w, 0.5 + i * 0.5], [w, w, 1 + i * 0.5]);
    for (k = [0 : 2]) let (w = WIDE / 2 + 0.03 + k * 0.09) box([-w, -w, 4.5 + k * 0.2], [w, w, 4.72 + k * 0.2]);
    box([-0.45, -0.45, CAP - 0.1], [0.45, 0.45, CAP + 0.12]);
    translate([0, 0, CAP + 0.1]) turned([[0.34, 0], [0.2, 0.1], [0.15, 0.22], [0.3, 0.36], [0.46, 0.62], [0.47, 0.84], [0.4, 0.96], [0.44, 1.0], [0.3, 1.12], [0.14, 1.2], [0, 1.24]], sides = 16);
    // the carved leaves round the belly of the vase
    for (i = [0 : 11]) rotate(i * 30) translate([0.4, 0, CAP + 0.62]) rotate([0, 24, 0]) scale([0.5, 1, 1]) cylinder(r1 = 0.05, r2 = 0.12, h = 0.34, $fn = 6);
  }
}
module pineapple() material(PALE) {
  translate([0, 0, 0]) turned([[0.2, 0], [0.1, 0.07], [0.1, 0.13], [0.22, 0.22], [0.25, 0.42], [0.2, 0.62], [0.1, 0.78], [0, 0.84]], sides = 12);
  // the scales of the fruit, in rings that step round by half, and its tuft
  for (k = [0 : 5]) let (z = 0.24 + k * 0.085, r = [0.215, 0.235, 0.235, 0.215, 0.175, 0.125][k]) for (i = [0 : 8]) rotate(i * 40 + k * 20) translate([r, 0, z]) rotate([0, -25, 0]) scale([0.6, 1, 1]) cylinder(r1 = 0.075, r2 = 0.02, h = 0.11, $fn = 4);
  for (i = [0 : 5]) rotate(i * 60) translate([0.06, 0, 0.74]) rotate([0, 22, 0]) cylinder(r1 = 0.045, r2 = 0.005, h = 0.2, $fn = 4);
}
// Half of the wrought iron gates
module leaf(s) {
  x0 = s * 0.03;  x1 = s * (PIERS[1] - WIDE / 2);
  material("black-iron") {
    for (z = [0.12, 1.15, 1.35, 3.3]) box([min(x0, x1), -0.03, z], [max(x0, x1), 0.03, z + 0.06]);
    for (i = [0 : 16]) let (x = x0 + (x1 - x0) * i / 16) box([x - 0.014, -0.014, 0.1], [x + 0.014, 0.014, 3.35 + 0.1]);
    for (x = [x0, x1]) box([x - 0.045, -0.045, 0.05], [x + 0.045, 0.045, 3.5]);
  }
}

part("gates") { for (x = PIERS) translate([x, 0, 0]) gatepier(); for (s = [-1, 1]) translate([s * 2.7, 0, 0]) rotate(s * 75) translate([-s * 2.7, 0, 0]) leaf(s); }   // they stand open

part("railings") for (s = [-1, 1]) {
  a = s * 4.5;  b = s > 0 ? EAST : WEST;  n = 6;
  material("garden-brick") box([min(a, b), 0.02, LOW - 0.4], [max(a, b), 0.5, 0.12]);
  material(STONE) box([min(a, b), -0.06, 0.12], [max(a, b), 0.58, 0.26]);
  for (i = [1 : n]) translate([a + (b - a) * i / n, 0.26, 0]) { material(PALE) { box([-0.27, -0.27, 0], [0.27, 0.27, RAIL + 0.12]); box([-0.35, -0.35, RAIL + 0.12], [0.35, 0.35, RAIL + 0.25]); } translate([0, 0, RAIL + 0.24]) pineapple(); }
  translate([0, 0, 0.26]) railings([[a, 0.26], [b, 0.26]], height = RAIL - 0.26, gap = 0.3, post = 3.2, heads = "none");
}
