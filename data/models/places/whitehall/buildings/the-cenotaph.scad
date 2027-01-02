use <openheritage-1.scad>

// x runs east and y north along Whitehall. Zero is the middle of the stone, at the level of the road.
// The plan, the steps and the heights of the shoulders and the top are from the laser survey of 2020. The setbacks
// between them are read from photographs.
STONE = "portland-stone";

// [height where it begins and ends, width and length at its foot, and at its top]
BLOCKS = [
  [0.4, 1.15, 3.2, 5.1, 3.18, 5.08], [1.15, 2.2, 3.1, 5, 2.95, 4.8], [2.2, 2.42, 2.9, 4.72, 2.62, 4.45],
  [2.42, 6.05, 2.56, 4.4, 2.4, 4.1], [6.05, 7.7, 2.38, 3.98, 2.3, 3.84], [7.7, 8.35, 2.24, 3.68, 2.2, 3.62],
  [8.35, 8.75, 2.12, 3.52, 2.1, 3.48], [8.75, 9.1, 2.02, 3.36, 2, 3.32], [9.1, 10.2, 1.84, 3.16, 1.8, 3.1],
  [10.2, 10.38, 2.02, 3.34, 2.06, 3.38], [10.38, 10.55, 1.3, 2, 1.3, 2]
];

// A wreath of stone laurel, upright and facing minus y
module wreath(radius) material(STONE) for (k = [0 : 27])
  rotate([0, k * 360 / 28, 0]) translate([radius, -0.05, 0]) rotate([0, 20, 0]) scale([1.1, 0.8, 1.5]) sphere(r = 0.15, $fn = 7);

// Letters made of straight strokes, each [from, to] on a grid 2 wide and 4 high, because OpenSCAD has no fonts here
function strokes(c) = c == "A" ? [[0,0,1,4],[1,4,2,0],[0.4,1.4,1.6,1.4]] : c == "C" ? [[2,3.4,1.4,4],[1.4,4,0.6,4],[0.6,4,0,3],[0,3,0,1],[0,1,0.6,0],[0.6,0,1.4,0],[1.4,0,2,0.6]]
  : c == "D" ? [[0,0,0,4],[0,4,1.2,4],[1.2,4,2,3],[2,3,2,1],[2,1,1.2,0],[1.2,0,0,0]] : c == "E" ? [[0,0,0,4],[0,4,1.7,4],[0,2.1,1.4,2.1],[0,0,1.7,0]]
  : c == "G" ? [[2,3.4,1.4,4],[1.4,4,0.6,4],[0.6,4,0,3],[0,3,0,1],[0,1,0.6,0],[0.6,0,2,0.2],[2,0.2,2,1.8],[2,1.8,1.2,1.8]] : c == "H" ? [[0,0,0,4],[2,0,2,4],[0,2.1,2,2.1]]
  : c == "I" ? [[1,0,1,4]] : c == "L" ? [[0,4,0,0],[0,0,1.7,0]] : c == "M" ? [[0,0,0,4],[0,4,1,1.2],[1,1.2,2,4],[2,4,2,0]] : c == "N" ? [[0,0,0,4],[0,4,2,0],[2,0,2,4]]
  : c == "O" || c == "0" ? [[0.6,0,0,1],[0,1,0,3],[0,3,0.6,4],[0.6,4,1.4,4],[1.4,4,2,3],[2,3,2,1],[2,1,1.4,0],[1.4,0,0.6,0]] : c == "R" ? [[0,0,0,4],[0,4,1.4,4],[1.4,4,1.9,3.1],[1.9,3.1,1.4,2.1],[1.4,2.1,0,2.1],[1,2.1,2,0]]
  : c == "S" ? [[2,3.5,1.3,4],[1.3,4,0.4,4],[0.4,4,0,3.1],[0,3.1,0.4,2.3],[0.4,2.3,1.6,1.7],[1.6,1.7,2,0.9],[2,0.9,1.5,0],[1.5,0,0.5,0],[0.5,0,0,0.5]] : c == "T" ? [[1,0,1,4],[0,4,2,4]]
  : c == "U" ? [[0,4,0,1],[0,1,0.6,0],[0.6,0,1.4,0],[1.4,0,2,1],[2,1,2,4]] : c == "W" ? [[0,4,0.5,0],[0.5,0,1,3],[1,3,1.5,0],[1.5,0,2,4]] : c == "X" ? [[0,0,2,4],[0,4,2,0]] : c == "V" ? [[0,4,1,0],[1,0,2,4]] : c == "1" ? [[1,0,1,4],[1,4,0.4,3.4]] : [];
module letters(words, high, z, paint, thick = 0.1) {
  one = high / 4;
  material(paint) for (n = [0 : len(words) - 1]) for (s = strokes(words[n]))
    bar([((n - len(words) / 2) * 2.9 + 0.45 + s[0]) * one, 0, z + s[1] * one], [((n - len(words) / 2) * 2.9 + 0.45 + s[2]) * one, 0, z + s[3] * one], high * thick);
}

// A silk flag that hangs from its pole in folds, towards `side`. Each stripe is [from, to, its material], across the flag
module flag(side, stripes) {
  function foot(k) = 3.05 + 0.11 * k;
  for (s = stripes) material(s[2]) for (k = [s[0] : 1 : s[1] - 1]) hull() for (e = [k, k + 1])
    for (at = [[0.014 * e, 6.55 - 0.16 * e], [0.075 * e, (6.5 + foot(e)) / 2], [0.085 * e - 0.1, foot(e)]])
      translate([side * at[0], -0.34 - 0.1 * (e % 2), at[1]]) cylinder(r = 0.012, h = 0.02, $fn = 4);
  material("gilding") {
    bar([0, -0.34, 2.35], [0, -0.34, 6.95], 0.06);
    for (z = [2.5, 6.7, 6.95]) translate([0, -0.34, z]) scale([1, 1, 1.5]) sphere(r = 0.08, $fn = 8);
  }
}
UNION = [[0, 1, "deep-blue-paint"], [1, 2, "fresh-white-paint"], [2, 3, "red-paint"], [3, 4, "fresh-white-paint"], [4, 5, "deep-blue-paint"], [5, 6, "red-paint"], [6, 7, "deep-blue-paint"]];
function ensign(field) = [[0, 1, "deep-blue-paint"], [1, 2, "red-paint"], [2, 7, field]];

part("stone") {
  material(STONE) {
    // the kerb and three steps
    box([-3.75, -4.95, -0.5], [3.35, 4.95, 0.1]);
    box([-2.95, -4.1, 0], [2.95, 4.1, 0.2]);
    box([-2.65, -3.75, 0], [2.65, 3.75, 0.3]);
    box([-2.35, -3.4, 0], [2.35, 3.4, 0.42]);
    for (b = BLOCKS) hull() {
      box([-b[2] / 2, -b[3] / 2, b[0] - 0.02], [b[2] / 2, b[3] / 2, b[0]]);
      box([-b[4] / 2, -b[5] / 2, b[1] - 0.01], [b[4] / 2, b[5] / 2, b[1]]);
    }
  }
  translate([0, 0, 10.58]) rotate([-90, 0, 0]) wreath(0.48);
  for (end = [[-1, -2.02, 1, -2.02], [1, 2.02, -1, 2.02]]) stand([end[0], end[1]], [end[2], end[3]]) translate([1, 0, 0]) {
    translate([0, -0.02, 6.45]) wreath(0.78);
    material(STONE) for (side = [-1, 1]) {
      box([side * 0.11 - 0.05, -0.13, 4.55], [side * 0.11 + 0.05, 0.2, 5.6]);
      box([side * 0.9 - 0.1, -0.1, 7.25], [side * 0.9 + 0.1, 0.1, 7.45]);
    }
    translate([0, -0.15, 0]) {
      letters("THE", 0.19, 4.1, "worn-grey-stone");
      letters("GLORIOUS", 0.19, 3.78, "worn-grey-stone");
      letters("DEAD", 0.19, 3.46, "worn-grey-stone");
    }
  }
}
part("flags") for (side = [[-1.23, 2, -1.23, -2, "sky-blue-paint", "red-paint"], [1.23, -2, 1.23, 2, "fresh-white-paint", "deep-blue-paint"]])
  stand([side[0], side[1]], [side[2], side[3]]) translate([2, 0, 0]) {
    translate([-0.75, 0, 0]) flag(-1, ensign(side[4]));
    flag(-1, UNION);
    translate([0.75, 0, 0]) flag(1, ensign(side[5]));
  }
