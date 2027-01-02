// Waterloo Bridge, from its end beside Somerset House across to the South Bank.
// x runs along the river towards the east and y away from it, as in the South Wing. The bridge crosses at a slight angle.
use <openheritage-1.scad>
FACE = "concrete";  // it is Portland stone, but in tall smooth slabs streaked by rain, and our Portland stone has small blocks
WIDE = 25.4;  // between the outsides of the parapets, from the laser survey
ROAD = [[8, 14.58], [-40, 14.7], [-100, 14.82], [-200, 14.91], [-260, 14.84], [-380, 14.55], [-407, 14.5]];  // the height of the road: the survey as far as -270
PIERS = [-74.5, -151.5, -228.4, -305.3];  // the middle of each, from OpenStreetMap, and the survey for the first three
HALF = 2.15;  // half the thickness of a pier
ENDS = [0.3, -379.8];  // where the first and last spans meet their banks
// Each span is part of a circle underneath. Two photographs, one from the river and one from the South Bank, gave the same curve for
// the middle span to 0.15 m, and the second gave the same for the span north of it. The others are taken to be alike.
ROUND = 140;
CROWN = 2.4;  // from the road down to the underside in the middle of a span
SPRING = 7.7;  // the top of a pier, where the beams rest
BEAM = [5.2, WIDE / 2 - 0.1];  // the two hollow beams, with an open space between them
STONE = 15.6 - 14.9;  // from the road to the top of the stone parapet
LAMPS = [for (i = [0 : 10]) -8.4 - 36.5 * i];  // five were placed by those photographs, and the rest go on at the same distance
NAMES = [PIERS[1], PIERS[2]];  // over the second pier on the west side and the third on the east

function road(y, i = 0) = y >= ROAD[i + 1][0] || i == len(ROAD) - 2 ?
  ROAD[i][1] + (ROAD[i + 1][1] - ROAD[i][1]) * (y - ROAD[i][0]) / (ROAD[i + 1][0] - ROAD[i][0]) : road(y, i + 1);
FROM = concat([ENDS[0]], [for (p = PIERS) p - HALF]);
TO = concat([for (p = PIERS) p + HALF], [ENDS[1]]);
STEPS = 16;
// The underside, from north to south
UNDER = [for (i = [0 : 4]) let (middle = (FROM[i] + TO[i]) / 2, half = (FROM[i] - TO[i]) / 2)
  for (k = [0 : STEPS]) let (out = half * (1 - 2 * k / STEPS))
    [middle + out, road(middle) - CROWN - ROUND + sqrt(ROUND * ROUND - out * out)]];

// A long piece that follows the road, between two places across the bridge and two heights above the road
module along(x, z, y = [8, -407]) {
  ys = concat([y[0]], [for (r = ROAD) if (r[0] < y[0] && r[0] > y[1]) r[0]], [y[1]]);
  translate([x[0], 0, 0]) rotate([90, 0, 90]) linear_extrude(x[1] - x[0])
    polygon(concat([for (v = ys) [v, road(v) + z[1]]], [for (i = [len(ys) - 1 : -1 : 0]) [ys[i], road(ys[i]) + z[0]]]));
}
// What is above the curve of the spans, `up` from it, as far as `top` above the road
module over(x, up, top) translate([x[0], 0, 0]) rotate([90, 0, 90]) linear_extrude(x[1] - x[0])
  polygon(concat([for (p = UNDER) p + [0, up]], [for (i = [len(ROAD) - 2 : -1 : 1]) [ROAD[i][0], road(ROAD[i][0]) + top]], [[ENDS[0], road(ENDS[0]) + top]]));
module band(x, up) translate([x[0], 0, 0]) rotate([90, 0, 90]) linear_extrude(x[1] - x[0])
  polygon(concat(UNDER, [for (i = [len(UNDER) - 1 : -1 : 0]) UNDER[i] + [0, up]]));
module both() for (side = [0, 1]) mirror([side, 0, 0]) children();

// The letters of the name, as strokes on a grid 2 wide and 4 high
LETTERS = [
  ["W", [[0, 4], [0.5, 0], [1, 3], [1.5, 0], [2, 4]]], ["A", [[0, 0], [1, 4], [2, 0]], [[0.4, 1.3], [1.6, 1.3]]],
  ["T", [[0, 4], [2, 4]], [[1, 4], [1, 0]]], ["E", [[2, 4], [0, 4], [0, 0], [2, 0]], [[0, 2], [1.6, 2]]],
  ["R", [[0, 0], [0, 4], [1.6, 4], [2, 3.4], [2, 2.6], [1.6, 2], [0, 2]], [[1, 2], [2, 0]]], ["L", [[0, 4], [0, 0], [2, 0]]],
  ["O", [[0.6, 0], [0, 1], [0, 3], [0.6, 4], [1.4, 4], [2, 3], [2, 1], [1.4, 0], [0.6, 0]]],
  ["B", [[0, 0], [0, 4], [1.5, 4], [1.9, 3], [1.5, 2.1], [0, 2.1]], [[1.5, 2.1], [2, 1], [1.5, 0], [0, 0]]],
  ["I", [[1, 0], [1, 4]]], ["D", [[0, 0], [0, 4], [1.2, 4], [2, 3], [2, 1], [1.2, 0], [0, 0]]],
  ["G", [[2, 3.3], [1.4, 4], [0.6, 4], [0, 3], [0, 1], [0.6, 0], [1.5, 0], [2, 0.8], [2, 1.8], [1.2, 1.8]]]];
NAME = "WATERLOO BRIDGE";
module name() for (i = [0 : len(NAME) - 1]) translate([(i - 7) * 0.68 - 0.2, 0]) for (l = LETTERS) if (l[0] == NAME[i])
  linear_extrude(0.05) for (s = [1 : len(l) - 1]) for (k = [0 : len(l[s]) - 2])
    hull() for (p = [l[s][k], l[s][k + 1]]) translate(p * 0.112) square(0.1, center = true);

rotate(4.457) {
  // The two beams, which carry everything, and the cross beams and road between them
  material("brown-concrete") both() over([BEAM[0], BEAM[1] - 0.4], 0.01, -0.3);
  material("brown-concrete") both() band([BEAM[1] - 0.5, BEAM[1] - 0.05], 0.45);
  material("brown-concrete") for (y = [-3.5 : -3.85 : -378]) box([-BEAM[0] - 0.1, y - 0.2, road(y) - 1.9], [BEAM[0] + 0.1, y + 0.2, road(y) - 0.4]);
  material("concrete") along([-BEAM[1] + 0.1, BEAM[1] - 0.1], [-0.6, -0.2]);
  // The stone outside, with a ledge under the parapet and grooves along it
  material(FACE) both() {
    over([BEAM[1] - 0.45, BEAM[1]], 0.42, -0.2);
    along([BEAM[1] - 0.5, BEAM[1] + 0.13], [-0.22, 0.03]);
    along([BEAM[1] - 0.65, BEAM[1] + 0.02], [0.02, STONE]);
    for (k = [0 : 2]) along([BEAM[1] - 0.2, BEAM[1] + 0.08], [0.1 + k * 0.17, 0.2 + k * 0.17]);
    along([BEAM[1] - 0.7, BEAM[1] + 0.1], [STONE - 0.14, STONE]);
  }
  // The road, the raised strip down the middle and the pavements
  material("tarmac") along([-9.1, 9.1], [-0.25, 0]);
  material("paving") { along([-1, 0.9], [-0.1, 0.17]); both() along([9, 12.2], [-0.25, 0.1]); }
  // White railings on the parapet
  material("white-paint") both() {
    for (z = [0.16, 0.38, 0.6]) along([WIDE / 2 - 0.42, WIDE / 2 - 0.34], [STONE + z - 0.04, STONE + z + 0.04]);
    for (y = [6.5 : -2.5 : -405]) translate([WIDE / 2 - 0.2, y, road(y) + STONE - 0.05]) {
      cylinder(r = 0.07, h = 0.77, $fn = 6);
      translate([-0.18, -0.03, 0.62]) cube([0.18, 0.06, 0.06]);
    }
  }
  // Lamps with two arms
  material("grey-paint") for (y = LAMPS) translate([0, y, road(y)]) {
    cylinder(r1 = 0.13, r2 = 0.07, h = 10, $fn = 8);
    bar([-1.1, 0, 10.1], [1.1, 0, 10.1], 0.08);
    for (side = [-1, 1]) translate([side * 1.15 - 0.4, -0.16, 10.03]) cube([0.8, 0.32, 0.13]);
  }
  material("white-paint") {
    translate([-BEAM[1] - 0.01, NAMES[0], road(NAMES[0]) - 0.85]) rotate([90, 0, -90]) name();
    translate([BEAM[1] + 0.01, NAMES[1], road(NAMES[1]) - 0.85]) rotate([90, 0, 90]) name();
  }
  // Lights for boats hang in the middle of the second and third spans
  material("aluminium") for (i = [1, 2]) both() for (d = [-0.5, 0.5]) let (y = (FROM[i] + TO[i]) / 2)
    box([BEAM[1] + 0.05, y + d - 0.06, road(y) - CROWN + 0.15], [BEAM[1] + 0.2, y + d + 0.06, road(y) + STONE + 0.5]);
  // The piers: a pointed foot in the river, a wall with a lower middle, and a sloping buttress at each end
  for (p = PIERS) translate([0, p, 0]) {
    material("weathered-concrete") linear_extrude(4.6) both() polygon([[0, -HALF], [13.1, -HALF], [17.2, -0.3], [17.2, 0.3], [13.1, HALF], [0, HALF]]);
    material(FACE) {
      both() box([BEAM[0], -HALF + 0.1, 4.5], [13, HALF - 0.1, SPRING + 0.1]);
      box([-BEAM[0] - 0.1, -HALF + 0.25, 4.5], [BEAM[0] + 0.1, HALF - 0.25, 6.9]);
      both() {
        hull() { box([12, -0.65, 8.5], [12.75, 0.65, 8.6]); box([12, -HALF + 0.1, 4.5], [13, HALF - 0.1, 4.6]); box([16.3, -0.3, 4.5], [16.5, 0.3, 4.6]); }
      }
    }
    material("black-iron") for (y = [-HALF + 0.4, HALF - 0.4]) {
      for (z = [0.55, 1.05]) bar([-BEAM[0], y, 6.9 + z], [BEAM[0], y, 6.9 + z], 0.05);
      for (x = [-4.5 : 1.5 : 4.5]) bar([x, y, 6.9], [x, y, 7.95], 0.05);
    }
  }
  // The walls at both ends
  material(FACE) {
    box([-WIDE / 2 - 0.1, ENDS[0], 0], [WIDE / 2 + 0.1, 8, road(4) - 0.3]);
    box([-WIDE / 2 - 0.1, -407, 0], [WIDE / 2 + 0.1, ENDS[1], road(-400) - 0.3]);
  }
}
