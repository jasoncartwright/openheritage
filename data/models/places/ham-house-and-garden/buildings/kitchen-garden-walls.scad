// The walls between the lawns, the Wilderness and the kitchen garden of Ham House. Zero is the ground at the corner where
// lawns and Wilderness meet. Lengths are in metres. The axes are those of the house:
// x runs east along it, and y north. Lines, heights and piers are from the laser points.
// The gates are a guess.

use <openheritage-1.scad>

BRICK = "garden-brick";  COPING = "lichened-coping";  STONE = "stained-grey-stone";
THICK = 0.36;

// [height, [[x, y, ground], ...]]
WALLS = [
  [3.0, [[-2.8, -86.9, 1.17], [-2.7, -75.9, 0.89], [-2.5, -65.0, 0.86], [-1.9, -51.7, 0.79], [-1.3, -38.3, 0.36], [-0.7, -25.0, 0.14], [-0.4, -12.5, 0.05], [0.0, 0.0, 0.0]]]  /* between the Wilderness and the nursery */,
  [2.9, [[0.1, 1.0, 0.01], [0.5, 10.0, 0.0], [1.0, 25.2, -0.09], [1.6, 40.3, -0.04], [2.1, 55.5, -0.11], [2.7, 71.5, -0.05]]]  /* between the lawns and the kitchen garden */,
  [2.6, [[2.8, 75.4, 0.08], [3.1, 87.0, 0.36], [3.3, 92.5, 1.14]]]  /* beside the terrace */,
  [2.9, [[-11.9, 92.2, 0.28], [3.3, 92.4, 1.15]]]  /* from the orangery to the corner */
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

// into the kitchen garden, at the west end of the terrace
part("kitchen-gates") translate([84.40, -86.50, 0.90]) translate([-81.7, 159.95, -0.9]) { for (s = [-1, 1]) translate([0, s * 1.75, 0]) gatepier(0.85, 3.4, 1.0); rotate(90) iron(1.3, 2.6, 0.35); }
