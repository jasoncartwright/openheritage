use <openheritage-1.scad>

// The porch is on Whitehall, to the east; x runs east and y north. The plan is from OpenStreetMap and the roofs are from the
// laser surveys of 2018 and 2020. The levels are read from photographs of the two fronts.
STONE = "portland-stone";
WALL = 6.5; // the screen wall to Whitehall, without its balustrade
$fn = 12;
ROWS = [[0.9, 1.2, 1.6], [4.2, 1.3, 3.2], [9.1, 1.25, 2.1]];
module sashes(a, b, n, rows = ROWS) stand(a, b) for (k = [0 : n - 1], r = rows) translate([(k + 0.5) * norm(b - a) / n, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.15, fill = "sash-window", sides = STONE);

part("house") {
  openings() {
    material(STONE) { box([-24.6, -1.8, -1], [-4.2, 22.4, 13.9]); box([-23, -6.2, -1], [-9.2, -1.5, 11.8]); box([-13, 22, -1], [-8.5, 28, 12.6]); }
    stand([-24.6, 22.4], [-24.6, -1.8]) {
      for (k = [0 : 6], r = ROWS) if (k < 2 || k > 4 || r[0] > 9) translate([12.1 + (k - 3) * 3.3, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.15, fill = "sash-window", sides = STONE);
      translate([12.1, 0, 3.6]) opening("round", 7.4, 4.3, depth = 0.5, fill = STONE, sides = STONE, ring = STONE, ring_width = 0.4);
    }
    sashes([-4.2, -1.8], [-4.2, 22.4], 7, [[8.9, 1.25, 2.4]]); sashes([-23, -6.2], [-9.2, -6.2], 4); sashes([-8.5, 22.4], [-4.2, 22.4], 1);
  }
  stand([-24.6, 22.4], [-24.6, -1.8]) {
    for (k = [-1 : 1]) translate([12.1 + k * 2.2, 0.5, 3.7]) material("sash-window") slab(0.02, 0.05) translate([-0.8, 0]) square([1.6, k == 0 ? 3.3 : 2.3]);
    material(STONE) { box([0, -0.12, 3], [24.2, 0.05, 3.3]); box([0, -0.1, 8.5], [24.2, 0.05, 8.75]); }
  }
  cornice([[-24.6, -1.8], [-4.2, -1.8], [-4.2, 22.4], [-24.6, 22.4]], 13.9, 0.55, 0.6, STONE, closed = true);
  // the terrace along the back
  material(STONE) box([-26, -1, -1], [-24.5, 20, 3.3]);
  material("slate") hull() { box([-24, -1.2, 13.8], [-4.8, 21.8, 13.9]); box([-18.5, 4, 17.1], [-9.5, 17.5, 17.2]); }
  material("lead") { box([-23.2, -6.4, 11.7], [-9, -1.8, 12]); box([-13.1, 22, 12.5], [-8.4, 28.1, 12.9]); }
  for (y = [3.5, 10.2, 17]) stand([-4.2, y - 1], [-4.2, y + 1]) translate([1, 1.5, 14.4]) { material("white-paint") box([-0.75, 0, 0], [0.75, 2.5, 1.5]); material("sash-window") slab(0.02, 0.03) translate([-0.55, 0.15]) square([1.1, 1.2]); translate([0, 0, 1.5]) pediment(1.7, 0.45, "triangular", "white-paint", out = 0.1, deep = 2); }
  for (c = [[-17.5, 13.6], [-11, 13.8], [-17.3, 6.5], [-10.5, 6.8], [-17.3, -1], [-11.5, -0.7], [-17.5, 21.5], [-11.5, 21.5]]) translate([c[0], c[1], 14]) chimney_stack([2.4, 1.1], 5.6, STONE, cap = "slab", pots = 3);
}

// The round entrance hall, made for the Duke of York
part("rotunda") translate([4, 10.5, 0]) {
  material(STONE) { translate([0, 0, -1]) cylinder(r = 7.3, h = 9.8, $fn = 40); translate([0, 0, 8.6]) cylinder(r = 7.6, h = 0.4, $fn = 40); translate([0, 0, 9]) cylinder(r = 5.9, h = 0.9, $fn = 40); }
  material("lead") { translate([0, 0, 8.9]) cylinder(r1 = 7.5, r2 = 5.9, h = 0.6, $fn = 40); translate([0, 0, 9.8]) dome(5.9, 2, 32, 5); for (a = [0 : 15 : 345]) rotate(a) hull() { translate([5.7, 0, 10.05]) sphere(r = 0.09, $fn = 5); translate([1, 0, 11.8]) sphere(r = 0.09, $fn = 5); } }
  translate([0, 0, 11.6]) { material("window-glass") cylinder(r = 0.9, h = 0.35, $fn = 16); material("lead") { translate([0, 0, 0.35]) dome(1, 0.45, 16, 3); translate([0, 0, 0.7]) sphere(r = 0.25, $fn = 8); } }
}

part("street-front") {
  // the side wings and the wall between them, with columns standing in front of it
  openings() {
    material(STONE) { box([-4, 22.6, -1], [12.6, 30, WALL]); box([-9, -5.3, -1], [13.6, 0.3, WALL]); box([10.6, 0, -1], [12.2, 23, WALL]); }
    stand([12.2, 0], [12.2, 23]) { translate([11.5, 0, 0]) opening("round", 2.2, 4, depth = 0.5, fill = "dark-blue-paint", sides = STONE, ring = STONE, ring_width = 0.55, proud = 0.03); for (x = [1.2, 21.8]) translate([x, 0, 0]) opening("flat", 1.1, 2.3, depth = 0.3, fill = "dark-blue-paint", sides = STONE); }
  }
  stand([12.2, 0], [12.2, 23]) {
    for (x = [2.9, 5.5, 17.5, 20.1]) translate([x, -0.75, 0]) { column(5.2, 0.35, "ionic", STONE, sides = 16); material(STONE) { box([-0.45, -0.5, 5.2], [0.45, 0.8, WALL - 0.3]); box([-0.6, -0.65, WALL - 0.3], [0.6, 0.8, WALL]); box([-0.35, -0.3, WALL], [0.35, 0.3, WALL + 1]); translate([0, 0, WALL + 1]) turned([[0.25, 0], [0.42, 0.35], [0.4, 0.7], [0.15, 0.9], [0.05, 1.1]], 10); } }
    translate([0, 0.2, WALL]) { balustrade([[0, 0], [7, 0]], 0.95, STONE, pier = 2.5); balustrade([[16, 0], [23, 0]], 0.95, STONE, pier = 2.5); }
    material(STONE) for (z = [[5.15, 0.1, 0.25], [WALL, 0.3, 0.3]]) box([0, -z[1], z[0] - z[2]], [23, 0.05, z[0]]);
    railings([[2, -1.7], [7, -1.7]], 1.5); railings([[16, -1.7], [21, -1.7]], 1.5);
    // the porch over the pavement
    translate([11.5, 0, 0]) {
      for (x = [-3.9, -1.3, 1.3, 3.9]) translate([x, -4.6, 0]) column(5.4, 0.42, "ionic", STONE, sides = 20);
      for (x = [-3.9, 3.9]) material(STONE) box([x - 0.4, -0.6, 0], [x + 0.4, 0.1, 5.4]);
      for (x = [-1.7, 1.7]) material(STONE) box([x - 0.35, -0.3, 0], [x + 0.35, 0.1, 5.3]);
      material(STONE) box([-4.4, -5.1, 5.4], [4.4, 0, 6.2]);
      cornice([[-4.4, 0], [-4.4, -5.1], [4.4, -5.1], [4.4, 0]], 6.5, 0.35, 0.35, STONE);
      translate([0, -5.1, 6.5]) { pediment(9.4, 2, "triangular", STONE, out = 0.35, deep = 5); material(STONE) box([-0.45, -0.3, 2], [0.45, 0.6, 2.4]); }
    }
  }
  translate([0, 0, WALL]) { balustrade([[12.3, 23.2], [12.3, 29.9], [-3.8, 29.9]], 0.95, STONE, pier = 3.2, gap = 0.34); balustrade([[13.3, 0], [13.3, -5.1]], 0.95, STONE, pier = 2.6, gap = 0.34); }
  material("slate") { hull() { box([-3.6, 23, WALL - 0.1], [11.5, 29.4, WALL]); box([-3, 26, WALL + 1.5], [8, 26.2, WALL + 1.6]); } hull() { box([-8.8, -5, WALL - 0.1], [12.5, 0, WALL]); box([-6, -2.6, WALL + 1], [9, -2.4, WALL + 1.1]); } }
  material("lead") box([10.7, 0, WALL - 0.1], [12.1, 23, WALL + 0.05]);
}
