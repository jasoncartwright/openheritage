// The clipped evergreens of the Cherry Garden. Lengths are in metres, and zero is the gravel under the statue of Bacchus.
// The axes are those of the house: x runs east along its garden front, and y north towards the river.
// The lattice is traced from the photograph from the air of 2008 and the laser points of 2023, which has nearly every cone.

use <openheritage-1.scad>

STEP = [7.8, 9.15];          // from the middle of one diamond to the edge of the next
HALF = [6.35, 7.35];         // half of a diamond bed, across and along
SIDES = [[-15.6, 15.55], [-18.35, 18.2]];  // the outside of the beds
CONE = [1.25, 0.56];          // height and radius. The laser has 1.0 to 1.1 m, and seldom hits a tip
GROUND = 0.0;
YEW = "yew-hedge";
BEAM = "hedge";              // hornbeam is a fresher green than yew

DIAMONDS = [[-STEP[0], 0], [STEP[0], 0], [0, STEP[1]], [0, -STEP[1]]];
function diamond(c) = [[c[0] - HALF[0], c[1]], [c[0], c[1] - HALF[1]], [c[0] + HALF[0], c[1]], [c[0], c[1] + HALF[1]]];
// half diamonds along the four sides: [middle of the long side, which way it points]
TOPS = [for (s = [-1, 1], e = [-1, 1]) let (x = s * STEP[0], y = SIDES[1][e > 0 ? 1 : 0]) [[x - 6.05, y], [x + 6.05, y], [x, y - e * 7.1]]];
ENDS = [for (s = [-1, 1], e = [-1, 1]) let (y = s * STEP[1], x = SIDES[0][e > 0 ? 1 : 0]) [[x, y - 7.35], [x, y + 7.35], [x - e * 6.15, y]]];
BEDS = concat([for (d = DIAMONDS) diamond(d)], TOPS, ENDS);

// Low edging whose sides are dark and whose top is light, so that the pattern can be read from far away
module box_edge(bed) {
  middle = [for (k = [0, 1]) (min([for (p = bed) p[k]]) + max([for (p = bed) p[k]])) / 2];
  module ring(w, grow = 0) difference() { offset(delta = grow) polygon(bed); offset(delta = -w) polygon(bed); }
  material("box-hedge") translate([0, 0, GROUND - 0.25]) linear_extrude(0.58) ring(0.36);
  material("clipped-top") translate([0, 0, GROUND + 0.32]) linear_extrude(0.03) ring(0.3, -0.03);
}
module cones(bed) for (i = [0 : len(bed) - 1]) {
  a = bed[i];  b = bed[(i + 1) % len(bed)];
  c = [for (k = [0, 1]) let (s = [for (p = bed) p[k]]) (min(s) + max(s)) / 2];
  for (p = [a + (c - a) * 0.055, (a + b) / 2]) translate([p[0], p[1], GROUND - 0.1]) clipped_cone(CONE[0] + 0.1, CONE[1], blunt = 0.1, plant = YEW, sides = 20);
}

part("parterre") for (b = BEDS) { box_edge(b); cones(b); }

// The hedges round it, from the laser points
part("hedges") {
  hedge([[-23, 26.6, 0], [23.6, 26.9, 0]], 1.7, 4.1, plant = YEW, narrow = 0.06);               // north
  hedge([[-25.5, -27.1, 0.7], [25, -27, 0.7]], 1.5, 3.2, plant = YEW, narrow = 0.06);           // south, and the one beside the terrace
  hedge([[-25.5, -30.5, 0.9], [25, -30.4, 0.9]], 1.6, 3.1, plant = YEW, narrow = 0.06);
  // a low dark hedge in front of each tunnel of hornbeam, open in the middle
  for (s = [-1, 1], e = [-1, 1]) hedge([[s * 23.25, e > 0 ? 1.1 : -1.1, 0.1], [s * 23.25, e > 0 ? 25.8 : -26.3, 0.1]], 0.8, 1.45, plant = YEW, narrow = 0.05);
}

// The two tunnels: hornbeam trained over a path, on bare stems
part("tunnels") for (s = [-1, 1]) translate([s * 25.35, 0, 0.1]) {
  material(BEAM) difference() {
    hull() { box([-1.75, -26.5, 2.05], [1.75, 27, 4.1]); box([-1.35, -26.2, 1.95], [1.35, 26.7, 4.75]); }
    box([-1.1, -28, 1], [1.1, 28, 3]);
    for (w = [-1, 1]) translate([0, 0, 0]) box([w > 0 ? 0.9 : -2, -0.9, 0], [w > 0 ? 2 : -0.9, 0.9, 2.4]);
  }
  material("clipped-top") box([-1.3, -26, 4.74], [1.3, 26.5, 4.78]);
  material("bark") for (w = [-1, 1], y = [-25 : 2.5 : 25]) if (abs(y) > 1) translate([w * 1.4, y, -0.4]) cylinder(r1 = 0.1, r2 = 0.07, h = 2.7, $fn = 7);
}

// A sundial on a carved stone baluster, and plain oak benches
part("sundial") translate([0, -19.6, 0]) {
  material("weathered-stone") { box([-0.45, -0.45, -0.2], [0.45, 0.45, 0.08]); turned([[0.27, 0.08], [0.27, 0.2], [0.17, 0.28], [0.13, 0.42], [0.22, 0.66], [0.15, 0.82], [0.13, 0.9], [0.24, 0.98], [0.24, 1.04]], sides = 12); }
  material("green-bronze") { translate([0, 0, 1.04]) cylinder(r = 0.15, h = 0.02, $fn = 16); hull() { box([-0.01, -0.1, 1.05], [0.01, 0.1, 1.06]); box([-0.01, 0.08, 1.05], [0.01, 0.1, 1.2]); } }
}
