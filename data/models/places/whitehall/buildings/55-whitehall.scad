use <openheritage-1.scad>

// The three middle windows of the front are in a recess behind four columns. x runs back along Whitehall Place and y runs north along Whitehall, from the corner of the two. The plan is from OpenStreetMap
// and the roofs are from the laser surveys of 2018 and 2020. The levels are read from photographs.
STONE = "portland-stone";
W = 29.1; D = 23.5; END = 70.9;
STRING = 8.8; CORNICE = 18.4; TOP = 22.3;
$fn = 12;
module front() stand([0, W], [0, 0]) children();
module side() stand([0, 0], [D, 0]) children();
module sashes(a, b, n, rows) stand(a, b) for (k = [0 : n - 1], r = rows) translate([(k + 0.5) * norm(b - a) / n, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.3, fill = "sash-window", sides = STONE);
AT = [3.3, 9.6, 14.55, 19.5, 25.8];
MAIN = [[1.4, 1.7, 3.3], [5.9, 1.6, 2.2], [9.9, 1.5, 2.9], [14.3, 1.4, 1.9]];

part("corner-building") {
  openings() {
    material(STONE) { difference() { box([0, 0, -1], [D, W, CORNICE]); front() box([7.2, -1, STRING + 0.3], [21.9, 1.1, CORNICE - 1.7]); } box([0.5, 0.5, CORNICE - 0.5], [D, W - 0.5, TOP]); }
    front() for (k = [0 : 4]) translate([AT[k], 0, 0]) {
      if (k == 2) translate([0, 0, 0]) opening("round", 1.9, 4.3, depth = 0.6, fill = "door", sides = STONE);
      else for (r = [MAIN[0], MAIN[1]]) translate([0, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.35, fill = "sash-window", sides = STONE);
      if (k == 0 || k == 4) translate([0, 0, 9.5]) opening("round", 3, 6.6, depth = 0.6, fill = STONE, sides = STONE);
    }
    side() for (k = [0 : 5]) translate([2.6 + k * 3.55, 0, 0]) { for (r = MAIN) translate([0, 0, r[0]]) opening("flat", r[1] - 0.2, r[2], depth = 0.3, fill = "sash-window", sides = STONE); translate([0, 0.5, 19.2]) opening("flat", 1.3, 1.5, depth = 0.3, fill = "sash-window", sides = STONE); }
    sashes([D, W], [0, W], 6, MAIN);
  }
  front() {
    for (k = [1 : 3]) translate([AT[k], 1.1, 0]) {
      for (r = [MAIN[2], MAIN[3]]) translate([0, 0, r[0]]) { material("sash-window") slab(0.02, 0.04) translate([-r[1] / 2, 0]) square([r[1], r[2]]); material(STONE) for (s = [-1, 1]) box([s * (r[1] / 2 + 0.15) - 0.15, -0.15, -0.2], [s * (r[1] / 2 + 0.15) + 0.15, 0.05, r[2] + 0.2]); }
      translate([0, 0, 13]) pediment(2.4, 0.55, k == 2 ? "curved" : "triangular", STONE, out = 0.35);
      material(STONE) box([-1.1, -0.2, 16.2], [1.1, 0.05, 16.4]);
      translate([0, -0.8, STRING]) balustrade([[-1.4, 0], [1.4, 0]], 0.95, STONE, pier = 2.8, gap = 0.34);
    }
    for (x = [7.6, 12.1, 17, 21.5]) translate([x, 0.25, STRING + 0.3]) column(CORNICE - 2 - STRING, 0.52, "ionic", STONE, sides = 18);
    for (k = [0, 4]) translate([AT[k], 0.6, 0]) {
      translate([0, 0, 9.9]) { material("sash-window") slab(0.02, 0.04) translate([-0.85, 0]) square([1.7, 3.1]); material(STONE) for (s = [-1, 1]) box([s * 1.05 - 0.15, -0.3, -0.1], [s * 1.05 + 0.15, 0, 3.2]); }
      translate([0, 0, 13.1]) pediment(2.8, 0.7, "triangular", STONE, out = 0.5);
      translate([0, -0.6, STRING + 0.1]) balustrade([[-1.3, 0], [1.3, 0]], 0.9, STONE, pier = 2.6, gap = 0.34);
      material(STONE) translate([0, -0.62, 16.1]) for (x = [-1.6 : 0.4 : 1.6]) translate([x, 0, 0.35 * (x * x) / 2.56]) sphere(r = 0.26, $fn = 7);
    }
    // the doorway, with a balcony under a broken curve
    translate([AT[2], 0, 0]) {
      material(STONE) for (s = [-1, 1]) { box([s * 1.75 - 0.6, -0.9, -0.5], [s * 1.75 + 0.6, 0, 5]); box([s * 1.75 - 0.45, -1.15, 3.6], [s * 1.75 + 0.45, 0, 5]); }
      material(STONE) { box([-2.5, -1.2, 5], [2.5, 0, 5.4]); translate([0, 0, 5.4]) slab(0.1, 1.1) difference() { arch("round", 5, 2.5); arch("round", 3.9, 1.95); } }
      translate([0, 0, 5.6]) material("sash-window") slab(0.02, 0.04) translate([-0.8, 0]) square([1.6, 1.8]);
      railings([[-1.5, -1], [1.5, -1]], 0.9, gap = 0.16);
    }
    // round windows in the attic, with carved swags
    for (k = [1 : 3]) translate([14.55 + (k - 2) * 4.6, 0.5, 20.3]) { material("sash-window") slab(0.02, 0.05) circle(r = 0.72, $fn = 20); material(STONE) slab(0.02, 0.22) difference() { circle(r = 1, $fn = 20); circle(r = 0.72, $fn = 20); } material(STONE) for (s = [-1, 1], q = [0 : 3]) translate([s * (1.1 + q * 0.18), -0.1, 0.9 - q * 0.45]) sphere(r = 0.24, $fn = 7); }
    for (x = [3.3, 25.8]) material(STONE) difference() { box([x - 2, 0.4, 19.8], [x + 2, 0.6, 20.8]); box([x - 1.8, 0.3, 19.95], [x + 1.8, 0.46, 20.65]); }
  }
  side() for (k = [0 : 5]) translate([2.6 + k * 3.55, 0, 0]) {
    translate([0, 0, 13.1]) pediment(2.3, 0.6, k % 2 == 1 ? "curved" : "triangular", STONE, out = 0.4);
    material(STONE) { for (s = [-1, 1]) box([s * 0.85 - 0.15, -0.15, 9.8], [s * 0.85 + 0.15, 0.05, 13.1]); box([-1.1, -0.35, 9.4], [1.1, 0.05, 9.75]); box([-1, -0.25, 13.95], [1, 0.05, 14.2]); }
  }
  for (b = [[STRING, 0.3, 0.45], [1, 0.2, 1.9], [5.5, 0.08, 0.3], [CORNICE - 1.1, 0.12, 0.3]]) material(STONE) difference() { box([-b[1], -b[1], b[0] - b[2]], [D, W + b[1], b[0]]); box([0.2, 0.2, -5], [D + 1, W - 0.2, 60]); if (b[0] == STRING) box([-9, 9, 0], [0.1, 9.1, 0.1]); }
  cornice([[D, W], [0, W], [0, 0], [D, 0]], CORNICE, 0.95, 0.7, STONE, "brackets") ;
  translate([0, 0, TOP]) { balustrade([[D, W - 0.8], [0.8, W - 0.8], [0.8, 0.8], [D, 0.8]], 1.15, STONE, pier = 4.6, gap = 0.4); }
  cornice([[D, W - 0.5], [0.5, W - 0.5], [0.5, 0.5], [D, 0.5]], TOP, 0.3, 0.35, STONE);
  material("lead") box([0.6, 0.6, TOP - 0.1], [D, W - 0.6, TOP + 0.3]);
  material("weathered-lead") { box([10, 11, TOP], [15, 16, 25.4]); box([18, 17, TOP], [22.5, 22, 25.3]); }
}

part("whitehall-place") {
  // the plainer building behind it, stepping back as it rises
  rows = [[1.5, 1.9, 3], [5.9, 1.8, 2.2], [9.8, 1.7, 2.2], [13, 1.7, 2.1], [16.2, 1.7, 2], [19.3, 1.6, 1.7]];
  openings() {
    material(STONE) { box([D - 0.2, 1.8, -1], [END, W, 22.6]); box([D - 0.2, 0.3, -1], [END, 2.5, 8.6]); box([D - 3.5, 3, 22], [END - 1.6, W - 2.5, 25.9]); box([D - 2.5, 4.3, 25], [END - 2.4, W - 4.5, 29.5]); }
    stand([D, 0.3], [END, 0.3]) for (k = [0 : 12], r = [rows[0], rows[1]]) if (k != 7 || r[0] > 90) translate([1.9 + k * 3.65, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.3, fill = "sash-window", sides = STONE);
    stand([D, 0.3], [END, 0.3]) translate([1.9 + 7 * 3.65, 0, 0.7]) opening("flat", 2.1, 3.9, depth = 0.5, fill = "black-boards", sides = STONE);
    stand([D, 1.8], [END, 1.8]) for (k = [0 : 12], r = [for (q = [2 : 5]) rows[q]]) translate([1.9 + k * 3.65, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.25, fill = "sash-window", sides = STONE);
    sashes([END, W], [D, W], 13, rows); sashes([END, 1.8], [END, W], 7, rows);
    for (q = [[[D - 3.5, 3], [END - 1.6, 3], 13], [[END - 1.6, W - 2.5], [D - 3.5, W - 2.5], 13]]) sashes(q[0], q[1], q[2], [[23.3, 1.5, 1.7]]);
    for (q = [[[D - 2.5, 4.3], [END - 2.4, 4.3], 13], [[END - 2.4, W - 4.5], [D - 2.5, W - 4.5], 13]]) sashes(q[0], q[1], q[2], [[26.7, 1.4, 1.7]]);
  }
  material(STONE) { box([D, -0.1, 8.2], [END + 0.4, 2, 8.65]); box([D, 1.5, 22.2], [END + 0.3, W + 0.3, 22.6]); box([D - 3.7, 2.8, 25.6], [END - 1.4, W - 2.3, 25.95]); box([D - 2.7, 4.1, 29.2], [END - 2.2, W - 4.3, 29.55]); }
  material("lead") { box([D + 0.3, 2, 22.55], [END - 0.3, W - 0.3, 22.7]); box([D - 2.4, 4.4, 29.5], [END - 2.5, W - 4.6, 29.65]); }
  material("weathered-lead") { box([D + 3.5, 8, 29.5], [D + 12, 21, 32.4]); box([D + 27, 8, 29.5], [END - 5.5, 21, 32]); }
  // two piers by the door with a figure on each, and the royal arms between them
  translate([D + 1.9 + 7 * 3.65, 0.3, 0]) material(STONE) {
    for (s = [-1, 1]) { box([s * 1.85 - 0.55, -0.9, -0.5], [s * 1.85 + 0.55, 0, 5.3]); hull() { translate([s * 1.85, -0.45, 5.8]) sphere(r = 0.42, $fn = 9); translate([s * 1.85, -0.3, 6.7]) sphere(r = 0.34, $fn = 9); } translate([s * 1.85, -0.35, 7.25]) sphere(r = 0.24, $fn = 9); }
    translate([0, 0, 6.5]) scale([1, 0.3, 1.2]) sphere(r = 0.9, $fn = 12); for (q = [0 : 4]) box([-1.5, -1.6 + q * 0.3, -0.5], [1.5, 0, (q + 1) * 0.14]);
  }
}
