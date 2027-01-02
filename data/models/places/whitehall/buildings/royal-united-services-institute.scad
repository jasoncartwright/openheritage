use <openheritage-1.scad>

// x runs back from Whitehall and y runs north along it to the Banqueting House. The plan is from OpenStreetMap and the roofs are
// from the laser surveys of 2018 and 2020. The levels are read from the edges of two photographs of the Banqueting House.
STONE = "portland-stone";
CORNICE = 16.4; TOP = 18.2;
$fn = 16;
OUT = [[3.2, 20.9], [2.3, 20.9], [2, 33.8], [3, 33.8], [3, 37.4], [22.6, 37], [25.6, 35], [28.2, 31.8], [29.2, 27.4], [28.7, 23.2], [25.4, 20.9], [21.1, 19.9], [5, 20]];
ROWS = [[0.9, 1.3, 1.8], [4.5, 1.4, 2.3], [8.7, 1.2, 2.6], [13.1, 1.2, 1.5]];
N = 4; W = 9.4;
module sashes(a, b, n, rows = ROWS) stand(a, b) for (k = [0 : n - 1], r = rows) translate([(k + 0.5) * norm(b - a) / n, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.25, fill = "sash-window", sides = STONE);
module band(top, out, high) material(STONE) translate([0, 0, top - high]) linear_extrude(high) offset(delta = out) polygon(OUT);
module front() stand([2, 33.8], [2.2, 24.4]) children();
module bays() front() for (k = [0 : N - 1]) translate([(k + 0.5) * W / N, 0, 0]) children();
part("building") {
  openings() {
    material(STONE) translate([0, 0, -1]) linear_extrude(CORNICE + 1) polygon(OUT);
    front() for (k = [0 : N - 1]) translate([(k + 0.5) * W / N, 0, 0]) {
      if (k == 2) opening("flat", 1.3, 2.7, depth = 0.5, fill = "black-boards", sides = STONE); else translate([0, 0, 0.9]) opening("flat", 1.15, 1.8, depth = 0.35, fill = "sash-window", sides = STONE);
      translate([0, 0, 4.5]) opening("flat", 1.25, 2.3, depth = 0.35, fill = "sash-window", sides = STONE);
      translate([0, 0, 8.7]) opening("round", 1.15, 2.7, depth = 0.35, fill = "sash-window", sides = STONE);
      for (s = [-1, 1]) translate([s * 0.45, 0, 13.1]) opening("flat", 0.62, 1.6, depth = 0.25, fill = "sash-window", sides = STONE);
    }
    stand([3, 37.4], [3, 33.8]) for (r = [[1, 0.8, 1.2], [4.6, 0.85, 1.5], [8.6, 0.85, 1.5], [12.4, 0.85, 1.4]]) translate([2, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.2, fill = "sash-window", sides = STONE);
    sashes([5, 20], [21.1, 19.9], 5);
    for (i = [5 : 9]) sashes(OUT[i + 1], OUT[i], 1);
  }
  bays() {
    // pointed hoods on brackets over the arched windows
    translate([0, 0, 11.85]) pediment(2.05, 0.55, "triangular", STONE, out = 0.45);
    material(STONE) { for (s = [-1, 1]) box([s * 0.85 - 0.12, -0.3, 11.2], [s * 0.85 + 0.12, 0.05, 11.85]); box([-0.9, -0.2, 8.4], [0.9, 0.05, 8.65]); box([-0.95, -0.15, 4.25], [0.95, 0.05, 4.5]); }
  }
  // joints between the big stones below, and corner stones above
  front() {
    material("stained-grey-stone") for (z = [0.5 : 0.52 : 7]) for (k = [0 : N]) box([max(0, k * W / N - 0.42), -0.02, z], [min(W, k * W / N + 0.42), 0.05, z + 0.05]);
    material(STONE) for (q = [0 : 8]) box([0, -0.1, 8 + q * 0.62], [q % 2 == 0 ? 0.75 : 0.5, 0.05, 8.5 + q * 0.62]);
    // the carved frieze, as a row of plain scrolls
    material(STONE) for (k = [0 : 11]) translate([0.5 + k * 0.76, -0.02, 15.45]) scale([1, 0.35, 0.8]) sphere(r = 0.3, $fn = 8);
  }
  band(3.7, 0.12, 0.3); band(7.6, 0.35, 0.4); band(8.4, 0.12, 0.25); band(13, 0.15, 0.25); band(1, 0.12, 1.9);
  cornice([[3, 37.4], [3, 33.8], [2, 33.8], [2.3, 20.9]], CORNICE, 0.55, 0.45, STONE, "brackets");
  translate([0, 0, CORNICE]) { balustrade([[2.2, 33.6], [2.4, 24.4]], TOP - CORNICE, STONE, pier = 3.2, gap = 0.36, kind = "square"); material(STONE) { box([5, 20.1, 0], [21, 20.5, 1.2]); box([3.2, 33.8, 0], [3.5, 37, 1]); } }
  // the eight-sided corner next to Gwydyr House, with an open lantern on top
  translate([3.4, 22.5, 0]) {
    openings() { material(STONE) translate([0, 0, -1]) rotate(22.5) cylinder(r = 2.35, h = TOP + 1, $fn = 8); for (a = [-90, -45, 0], r = ROWS) rotate(a) translate([0, -2.35 * cos(22.5), r[0]]) opening("flat", 0.95, r[2], depth = 0.25, fill = "sash-window", sides = STONE); }
    for (z = [3.7, 7.6, 13, CORNICE, TOP]) material(STONE) translate([0, 0, z - 0.4]) rotate(22.5) cylinder(r1 = 2.4, r2 = 2.75, h = 0.4, $fn = 8);
    translate([0, 0, TOP]) {
      for (a = [22.5 : 45 : 337.5]) rotate(a) translate([1.35, 0, 0]) column(1.5, 0.17, "doric", STONE, sides = 8);
      material(STONE) { cylinder(r = 1.7, h = 0.15, $fn = 16); translate([0, 0, 1.5]) cylinder(r = 1.7, h = 0.3, $fn = 16); translate([0, 0, 2.9]) cylinder(r = 0.3, h = 0.5, $fn = 8); }
      material("stained-grey-stone") translate([0, 0, 1.8]) dome(1.5, 1.2, 16, 5);
    }
  }
  material("lead") translate([0, 0, CORNICE]) linear_extrude(0.12) offset(delta = -0.2) polygon(OUT);
  material("lead") { box([4.5, 24, CORNICE], [20.8, 36.8, 18.6]); box([9.5, 25.5, CORNICE], [13.8, 36.5, 20.3]); box([15, 20.6, CORNICE], [20.5, 34.8, 20.6]); }
  for (c = [[7, 21.8], [9.2, 35.4], [15.6, 21.6]]) translate([c[0], c[1], CORNICE]) chimney_stack([2.4, 1.2], 4, STONE, pots = 4);
}
