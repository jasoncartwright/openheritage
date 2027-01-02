use <openheritage-1.scad>

// x runs east to Whitehall and y runs north along it, from the south end of the front. The plan is from OpenStreetMap and the
// roofs are from the laser surveys of 2018 and 2020. The front is read from photographs, and the back is a guess.
STONE = "portland-stone";
BRICK = "dark-brown-brick";
CORNICE = 13;
$fn = 12;
function long(a, b) = norm(b - a);
ROWS = [[1.1, 1.25, 2.1], [5.5, 1.3, 2.6], [10, 1.2, 1.6]];
module sashes(a, b, n, rows = ROWS) stand(a, b) for (k = [0 : n - 1], r = rows) translate([(k + 0.5) * long(a, b) / n, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.12, fill = "sash-window", sides = BRICK);

part("house") {
  openings() {
    union() {
      // with a small court in the middle
      material(BRICK) { difference() { box([-23.5, 0, -1], [0, 27, CORNICE - 0.3]); box([-22.4, 13, -2], [-9.6, 19.2, 30]); } box([-1, 6.3, -1], [0.7, 17.9, CORNICE - 0.3]); }
      material(BRICK) box([-31.5, 4, -1], [-22, 26, 15.4]);
    }
    stand([0, 0], [0, 6.3]) for (x = [1.7, 4.8], r = ROWS) translate([x, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.12, fill = "sash-window", sides = BRICK);
    stand([0, 17.9], [0, 27]) for (x = [1.6, 4.6, 7.5], r = ROWS) translate([x, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.12, fill = "sash-window", sides = BRICK);
    stand([0.7, 6.3], [0.7, 17.9]) for (k = [-1 : 1], r = ROWS) if (k != 0 || r[0] > 2) translate([5.8 + k * 3.7, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.12, fill = "sash-window", sides = BRICK);
    stand([0.7, 6.3], [0.7, 17.9]) translate([5.8, 0, 0]) opening("flat", 1.35, 3.1, depth = 0.25, fill = "black-boards", sides = STONE);
    sashes([0, 27], [-22, 27], 6); sashes([-22, 0], [0, 0], 6); sashes([-31.5, 26], [-31.5, 4], 6); sashes([-31.5, 4], [-23.5, 4], 2);
  }
  stand([0, 0], [0, 27]) {
    for (w = [[1.7, 0], [4.8, 0], [8.4, -0.7], [15.8, -0.7], [19.5, 0], [22.5, 0], [25.4, 0]]) translate([w[0], w[1], 0]) material(STONE) {
      // big blocks, long and short, beside the ground floor windows
      for (s = [-1, 1], q = [0 : 5]) let (b = q % 2 == 0 ? 0.55 : 0.32) box([s > 0 ? 0.62 : -0.62 - b, -0.09, 0.95 + q * 0.41], [s > 0 ? 0.62 + b : -0.62, 0.05, 1.3 + q * 0.41]);
      box([-1.1, -0.1, 3.2], [1.1, 0.05, 3.6]);
      for (s = [-1, 1]) { box([s * 0.77 - 0.12, -0.07, 5.5], [s * 0.77 + 0.12, 0.05, 8.3]); box([s * 0.72 - 0.11, -0.07, 10], [s * 0.72 + 0.11, 0.05, 11.6]); }
      box([-1.05, -0.2, 8.1], [1.05, 0.05, 8.4]); box([-0.95, -0.12, 5.3], [0.95, 0.05, 5.5]); box([-0.85, -0.1, 9.8], [0.85, 0.05, 10]); box([-0.83, -0.08, 11.6], [0.83, 0.05, 11.8]);
    }
    translate([12.1, -0.7, 0]) {
      material(STONE) { for (s = [-1, 1], q = [0 : 7]) let (b = q % 2 == 0 ? 0.55 : 0.32) box([s > 0 ? 0.68 : -0.68 - b, -0.09, 0.1 + q * 0.4], [s > 0 ? 0.68 + b : -0.68, 0.05, 0.45 + q * 0.4]); box([-1.2, -0.1, 3.1], [1.2, 0.05, 3.6]); for (s = [-1, 1]) box([s * 0.8 - 0.15, -0.1, 5.5], [s * 0.8 + 0.15, 0.05, 8.3]); box([-1.2, -0.3, 8.1], [1.2, 0.05, 8.45]); }
      translate([0, -0.12, 4.6]) balustrade([[-0.9, 0], [0.9, 0]], 0.85, STONE, pier = 1.8, gap = 0.28);
      for (s = [-1, 1]) material(STONE) box([s * 0.72 - 0.11, -0.07, 10], [s * 0.72 + 0.11, 0.05, 11.7]);
    }
    for (z = [4.35, 5.15]) material(STONE) { box([0, -0.1, z - 0.22], [6.3, 0.05, z]); box([6.3, -0.8, z - 0.22], [17.9, 0.05, z]); box([17.9, -0.1, z - 0.22], [27, 0.05, z]); }
    cornice([[0, 0], [6.3, 0], [6.3, -0.7], [17.9, -0.7], [17.9, 0], [27, 0]], CORNICE, 0.45, 0.45, STONE, "brackets");
    translate([12.1, -0.7, CORNICE]) { pediment(12.4, 2.5, "triangular", STONE, field = BRICK, out = 0.45, deep = 0.2); translate([0, -0.02, 0.45]) material("sash-window") slab(0.02, 0.05) arch("round", 1.9, 0.95); }
  }
  material("slate") { difference() { hull() { box([-23.3, 0.3, CORNICE - 0.1], [-0.2, 26.7, CORNICE]); box([-21, 3, 14.4], [-3, 24, 14.5]); } box([-22.4, 13, 0], [-9.6, 19.2, 30]); } hull() { box([-3, 6, CORNICE], [0.5, 18.2, CORNICE + 0.1]); box([-4, 12, CORNICE + 2.3], [0.6, 12.2, CORNICE + 2.4]); } }
  material("weathered-lead") box([-17, 6, 14], [-8.5, 11.5, 16.8]);
  material("lead") box([-31.6, 3.9, 15.3], [-21.9, 26.1, 16]);
  for (y = [3, 22]) stand([0, y], [0, y + 3]) translate([1.5, 2, 13.3]) { material("white-paint") box([-0.7, 0, 0], [0.7, 2, 1.3]); material("sash-window") slab(0.02, 0.03) translate([-0.5, 0.15]) square([1, 1]); }
  for (c = [[-6, 2, 0], [-5, 20.5, 90], [-14, 25, 0], [-20, 2, 0]]) translate([c[0], c[1], 13]) rotate(c[2]) chimney_stack([2.4, 1.1], 4.2, BRICK, pots = 3);
}
