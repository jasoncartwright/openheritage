use <openheritage-1.scad>

// x runs east to Whitehall and y runs north along it. The plan is from OpenStreetMap and the roofs are from the laser surveys
// of 2018 and 2020. The levels, and the whole of the screen, are read from photographs.
STONE = "portland-stone";
BRICK = "dark-brown-brick";
CORNICE = 16.2;
$fn = 12;

// Measurements are from the corner of Horse Guards, and this brings them to the zero point
ZERO = [-15, -125, 0];
function long(a, b) = norm(b - a);
OUTLINE = [[7, 116.2], [7, 139.2], [35.6, 138.4], [35.9, 148.4], [32.3, 152.9], [30.9, 159.8], [4.7, 160.6], [-12.4, 161.9], [-12.4, 110.5], [0.4, 110.5], [0.9, 106.4], [35.4, 105.4], [35.7, 115.3]];
ROWS = [[1.3, 1.3, 2.3], [5.9, 1.35, 3], [11, 1.3, 2.2]];
module holes(a, b, n, rows = ROWS) stand(a, b) for (k = [0 : n - 1], r = rows) translate([(k + 0.5) * long(a, b) / n, 0, r[0]])
  opening("segmental", r[1], r[2], rise = 0.16, depth = 0.14, fill = "sash-window", sides = BRICK, ring = BRICK, ring_width = 0.01);
module corner(p, out) translate(p) material(STONE) for (q = [0 : 11]) let (w = q % 2 == 0 ? 0.9 : 0.6) box([out[0] > 0 ? -w : -0.08, out[1] > 0 ? -w : -0.08, 0.2 + q * 1.27], [out[0] > 0 ? 0.08 : w, out[1] > 0 ? 0.08 : w, 1.35 + q * 1.27]);
module roof(from, to, top, in = 2.2) material("slate") hull() { box([from[0], from[1], CORNICE - 0.1], [to[0], to[1], CORNICE]); box([from[0] + in, from[1] + in, top - 0.1], [to[0] - in, to[1] - in, top]); }

part("building") translate(ZERO) {
  openings() {
    material(BRICK) translate([0, 0, -1]) linear_extrude(CORNICE + 0.8) polygon(OUTLINE);
    holes([35.4, 105.4], [35.7, 115.3], 2); holes([35.6, 138.4], [35.9, 148.4], 2);
    holes([35.7, 115.3], [7, 116.2], 9); holes([7, 139.2], [35.6, 138.4], 9); holes([7, 116.2], [7, 121], 1); holes([7, 134.4], [7, 139.2], 1);
    holes([0.9, 106.4], [35.4, 105.4], 9); holes([-12.4, 161.9], [-12.4, 110.5], 15); holes([4.7, 160.6], [-12.4, 161.9], 5);
  }
  for (c = [[[35.4, 105.4], [1, -1]], [[35.7, 115.3], [1, 1]], [[35.6, 138.4], [1, -1]], [[35.9, 148.4], [1, 1]]]) corner(c[0], c[1]);
  for (b = [[CORNICE, 0.75, 0.3], [CORNICE - 0.3, 0.4, 0.4], [10, 0.1, 0.35], [5, 0.1, 0.3]]) material(STONE) translate([0, 0, b[0] - b[2]]) linear_extrude(b[2]) difference() { offset(delta = b[1]) polygon(OUTLINE); offset(delta = -0.2) polygon(OUTLINE); }
  roof([1, 105.5], [35.6, 115.4], 17.7); roof([1, 138.6], [35.8, 148.5], 17.3); roof([-12.3, 105.5], [7, 161], 18.5, 2.4); roof([-5, 148], [31, 160], 18.8);
  for (c = [[33, 106.3, 90], [33, 147.6, 90], [22, 106.3, 90], [22, 147.6, 90], [12, 147.6, 90], [3.5, 113, 0], [3.5, 128, 0], [3.5, 142, 0], [3.5, 155, 0], [-10, 120, 0], [-10, 135, 0], [-10, 150, 0]]) translate([c[0], c[1], 16.5]) rotate(c[2]) chimney_stack([1.3, 3.2], 4.6, BRICK, pots = 0);
  // the tall porch in the court
  translate([7, 127.7, 0]) {
    openings() {
      material(STONE) { box([-0.2, -6.9, -1], [0.3, 6.9, CORNICE]); }
      stand([0.3, -6.9], [0.3, 6.9]) for (k = [0 : 2], r = ROWS) translate([6.9 + (k - 1) * 4, 0, r[0]]) opening("flat", 1.4, r[2], depth = 0.25, fill = "sash-window", sides = STONE);
    }
    for (y = [-6, -2, 2, 6]) translate([3.3, y, 0.6]) column(12.6, 0.75, "ionic", STONE, sides = 18);
    material(STONE) { box([0, -7, -0.5], [4.3, 7, 0.6]); box([0, -6.9, 13.2], [4, 6.9, 15.2]); }
    cornice([[0, -6.9], [4, -6.9], [4, 6.9], [0, 6.9]], 15.5, 0.5, 0.5, STONE);
    stand([4, -6.9], [4, 6.9]) translate([6.9, 0, 15.5]) { pediment(14.8, 3.6, "triangular", STONE, out = 0.5, deep = 3.8); material(STONE) translate([0, -0.1, 1.2]) scale([1, 0.3, 1]) sphere(r = 0.75, $fn = 10); }
  }
}

// The screen along Whitehall: y from its south end, standing forward of the building
L = 44;
module block(y) translate([y, 0, 0]) {
  openings() {
    material(STONE) box([-3.6, 0, -0.5], [3.6, 3.7, 5.3]);
    for (k = [-1 : 1]) translate([k * 2, 0, 1.35]) opening("round", 1.25, 2.6, depth = 0.4, fill = STONE, sides = STONE);
  }
  material(STONE) { box([-3.68, -0.12, -0.5], [3.68, 0, 1.15]); for (k = [0 : 9]) box([-3.3 + k * 0.7, -0.07, 4.35], [-3.02 + k * 0.7, 0, 4.85]); }
  cornice([[-3.6, 3.7], [-3.6, 0], [3.6, 0], [3.6, 3.7]], 5.3, 0.3, 0.35, STONE);
  translate([0, 0, 5.3]) pediment(7.8, 1.4, "triangular", STONE, out = 0.35, deep = 3.5);
  translate([0, -0.05, 5.6]) material(STONE) scale([1, 0.15, 0.45]) sphere(r = 0.8, $fn = 10);
}
part("screen") translate(ZERO) stand([43.5, 105.1], [44.3, 149.2]) {
  block(3.6); block(L - 3.6);
  for (side = [0, 1]) translate([side * L, 0, 0]) mirror([side, 0, 0]) {
    // five columns in front of a plastered wall, with a gate next to the middle
    for (k = [0 : 4]) translate([8.6 + k * 2.15, 0.45, 0.15]) column(4.1, 0.33, "doric", STONE, sides = 16);
    material("cream-render") box([7, 2.7, -0.5], [16, 3, 4.3]);
    material("black-iron") for (k = [0 : 9]) box([16.1 + k * 0.17, 2.8, 0.1], [16.14 + k * 0.17, 2.84, 3]);
    material(STONE) { box([7, -0.3, -0.5], [18, 3.2, 0.15]); box([7.1, 0.1, 4.25], [18, 3.1, 4.95]); for (k = [0 : 15]) box([7.3 + k * 0.7, 0.03, 4.4], [7.58 + k * 0.7, 0.1, 4.9]); }
    cornice([[7.1, 0.1], [18, 0.1]], 5.3, 0.3, 0.35, STONE);
    material("lead") box([7, 0.2, 5.2], [18, 3.2, 5.34]);
    // a pier of the gate, a panel with a carving over it, and a winged horse lying on top
    material(STONE) { difference() { box([17.9, -0.35, -0.5], [20.2, 3.3, 5.3]); box([18.35, -0.4, 0.8], [19.75, -0.2, 3]); } box([18.2, -0.42, 3.4], [19.9, -0.3, 4.3]); box([17.9, -0.35, 5.3], [20.1, 1.6, 6]); }
    material(STONE) translate([19, 0.6, 6]) {
      hull() { translate([-0.6, 0, 0.45]) sphere(r = 0.42, $fn = 9); translate([0.5, 0, 0.55]) sphere(r = 0.42, $fn = 9); }
      hull() { translate([0.55, 0, 0.7]) sphere(r = 0.28, $fn = 8); translate([0.95, 0, 1.45]) sphere(r = 0.2, $fn = 8); }
      hull() { translate([0.95, 0, 1.5]) sphere(r = 0.2, $fn = 8); translate([1.3, 0, 1.2]) sphere(r = 0.11, $fn = 8); }
      for (s = [-1, 1]) hull() { translate([0.2, s * 0.3, 0.8]) sphere(r = 0.14, $fn = 6); translate([-0.7, s * 0.5, 1.75]) sphere(r = 0.1, $fn = 6); translate([-0.9, s * 0.4, 1]) sphere(r = 0.08, $fn = 6); }
      hull() { translate([0.7, -0.25, 0.3]) sphere(r = 0.14, $fn = 6); translate([1.2, -0.25, 0.12]) sphere(r = 0.1, $fn = 6); }
    }
  }
  // the arch over the way in
  translate([L / 2, 0, 0]) {
    openings() { material(STONE) box([-2, -0.2, 0], [2, 3.2, 5.3]); translate([0, -0.2, -0.01]) opening("round", 3.3, 4.6, depth = 3.4, sides = STONE, ring = STONE, ring_width = 0.3, proud = 0.08); }
    cornice([[-4.1, -0.35], [4.1, -0.35]], 5.3, 0.3, 0.35, STONE);
    translate([0, 0, 5.3]) balustrade([[-1.9, 0], [1.9, 0]], 0.75, STONE, pier = 1.9, gap = 0.3);
    material("black-iron") { for (k = [0 : 19]) box([-1.6 + k * 0.168, 1.6, 0.05], [-1.57 + k * 0.168, 1.64, 2.9]); for (z = [0.3, 1.3, 2.7]) box([-1.65, 1.58, z], [1.65, 1.66, z + 0.06]); }
  }
}
