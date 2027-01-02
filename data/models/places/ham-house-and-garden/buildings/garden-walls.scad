// The walls on the east and south of the gardens of Ham House, with their gates. Zero is the ground between the south
// gatepiers. Lengths are in metres. The axes are those of the house:
// x runs east along it, and y north. Lines, heights and piers are from the laser points.
// The crest over the south gates is from a photograph.

use <openheritage-1.scad>

BRICK = "garden-brick";  COPING = "lichened-coping";  STONE = "stained-grey-stone";
THICK = 0.36;

// [height, [[x, y, ground], ...]]
WALLS = [
  [3.2, [[80.2, 237.5, -0.44], [80.4, 222.6, -0.44], [80.5, 207.8, -0.71], [80.6, 192.9, -0.76], [80.8, 178.0, -0.75]]]  /* east wall of the garden */,
  [2.9, [[81.1, 158.5, -0.92], [81.2, 144.2, -0.93], [81.3, 130.0, -0.95], [81.4, 115.8, -0.97], [81.5, 101.5, -1.02], [81.6, 84.6, -0.95]]]  /* east wall beside the lawns */,
  [2.9, [[81.7, 78.6, -0.91], [81.8, 65.5, -0.81], [81.8, 52.4, -0.76], [81.9, 39.3, -0.64], [82.0, 26.2, -0.44], [82.0, 13.1, -0.21], [82.1, 0.0, 0.53]]]  /* east wall beside the Wilderness */,
  [3.3, [[82.1, -0.1, 0.55], [66.8, -0.1, 0.12], [51.5, 0.0, 0.1], [36.2, 0.0, 0.07], [20.9, 0.1, 0.15], [5.6, 0.1, 0.17]]]  /* south wall, east of the gate */,
  [3.4, [[-5.7, 0.0, 0.11], [-19.3, -0.1, 0.08], [-32.9, -0.1, 0.03], [-46.4, -0.2, -0.15], [-60.0, -0.3, -0.13], [-73.6, -0.3, -0.12], [-87.2, -0.4, 0.27]]]  /* south wall, west of the gate */
];

part("walls") for (w = WALLS) for (i = [0 : len(w[1]) - 2]) let (a = w[1][i], b = w[1][i + 1]) {
  material(BRICK) hull() for (p = [a, b]) translate([p[0], p[1], p[2] - 0.7]) cylinder(d = THICK, h = w[0] + 0.7, $fn = 8);
  material(COPING) hull() for (p = [a, b]) translate([p[0], p[1], p[2] + w[0]]) cylinder(d = THICK + 0.14, h = 0.1, $fn = 8);
  // a shallow pier where two lengths meet
  material(BRICK) translate([b[0], b[1], b[2]]) box([-0.3, -0.3, -0.7], [0.3, 0.3, w[0]]);
}

module gatepier(wide, cap, vase) material(STONE) {
  w = wide / 2;  n = floor((cap - 0.9) / 0.5);
  box([-w - 0.12, -w - 0.12, -0.7], [w + 0.12, w + 0.12, 0.45]);
  for (i = [0 : n - 1]) let (v = w - (i % 2 ? 0.1 : 0)) box([-v, -v, 0.45 + i * 0.5], [v, v, 0.95 + i * 0.5]);
  for (k = [0 : 2]) let (v = w + k * 0.1) box([-v, -v, 0.45 + n * 0.5 + k * (cap - 0.45 - n * 0.5) / 3 - 0.02], [v, v, 0.45 + n * 0.5 + (k + 1) * (cap - 0.45 - n * 0.5) / 3]);
  translate([0, 0, cap]) scale(vase / 1.3) turned([[0.36, 0], [0.36, 0.1], [0.14, 0.16], [0.18, 0.28], [0.46, 0.62], [0.5, 0.82], [0.36, 0.9], [0.42, 0.96], [0.2, 1.1], [0.08, 1.2], [0, 1.3]], sides = 14);
}
module iron(half, high, crest) material("black-iron") for (s = [-1, 1]) {
  n = floor(half / 0.2);
  for (i = [0 : n]) let (x = s * (0.04 + (half - 0.04) * i / n)) box([x - 0.014, -0.014, 0.05], [x + 0.014, 0.014, high + crest * (1 - i / n)]);
  for (z = [0.1, 1.1, high - 0.15]) box([min(s * 0.03, s * half), -0.03, z], [max(s * 0.03, s * half), 0.03, z + 0.06]);
}

// The gilded arms and scrolls over the middle of the gates
module crest() {
  material("gold-paint") {
    for (s = [-1, 1]) for (r = [[0.75, 0.28, 0.26], [1.25, 0.2, 0.19], [1.65, 0.14, 0.12], [0.55, 0.62, 0.15]]) translate([s * r[0], 0.02, r[1]]) rotate([90, 0, 0]) linear_extrude(0.04) difference() { circle(r = r[2], $fn = 16); circle(r = r[2] - 0.035, $fn = 16); }
    translate([0, 0.03, 0.55]) rotate([90, 0, 0]) linear_extrude(0.06) difference() { circle(r = 0.36, $fn = 24); circle(r = 0.3, $fn = 24); }
    for (x = [-0.2 : 0.1 : 0.2]) translate([x, 0, 0.9]) cylinder(r1 = 0.02, r2 = 0.045, h = 0.2, $fn = 6);
    box([-0.24, -0.03, 0.88], [0.24, 0.03, 0.94]);
  }
  material("grey-paint") translate([0, 0.02, 0.55]) rotate([90, 0, 0]) cylinder(r = 0.3, h = 0.04, $fn = 24);
}
part("south-gates") { for (s = [-1, 1]) translate([s * 4.7, 0, 0]) { gatepier(1.5, 5.65, 1.6); material(STONE) translate([s * 0.98, -0.15, 3.3]) { cylinder(r = 0.001, h = 0.01); hull() { box([-0.3, 0, 0], [0.3, 0.3, 0.2]); box([s > 0 ? -0.3 : 0.1, 0, 1.2], [s > 0 ? -0.1 : 0.3, 0.3, 1.3]); } } } iron(3.9, 3.9, 0); translate([0, 0, 3.95]) crest(); }
// at the end of the walk between the lawns and the Wilderness
part("east-gates") translate([81.7, 81.6, -1]) { for (s = [-1, 1]) translate([0, s * 2.45, 0]) gatepier(1.05, 4.1, 1.15); rotate(90) iron(1.9, 3.2, 0.15); }
// the grille across the east end of the terrace
part("terrace-grille") translate([80.9, 168.2, -0.3]) rotate(90) iron(9.7, 3.3, 0);
