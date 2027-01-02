use <openheritage-1.scad>

// y runs north along Whitehall and x runs back along Great Scotland Yard, from the corner of the two. The plan is from
// OpenStreetMap and the roof is from the laser surveys of 2018 and 2020. The fronts are read from a photograph.
STONE = "portland-stone";
BRICK = "dark-red-brick";
W = 8.3; D = 14.3; CORNICE = 14.4; TOP = 17.8;
$fn = 12;
ROWS = [[4.9, 1, 2.3, "flat"], [8.6, 1, 2, "flat"], [11.7, 1, 1.8, "round"], [15, 1, 1.8, "round"]];
module dress(r) { material("white-paint") { for (s = [-1, 1]) box([s * (r[1] / 2 + 0.1) - 0.1, -0.1, 0], [s * (r[1] / 2 + 0.1) + 0.1, 0.05, r[2] - (r[3] == "round" ? 0.5 : 0)]); box([-r[1] / 2 - 0.3, -0.18, -0.18], [r[1] / 2 + 0.3, 0.05, 0]); if (r[3] == "flat") box([-r[1] / 2 - 0.3, -0.2, r[2]], [r[1] / 2 + 0.3, 0.05, r[2] + 0.25]); } if (r[3] == "round") material("white-paint") translate([0, 0, 0]) slab(0.02, 0.1) difference() { arch("round", r[1] + 0.4, r[2] + 0.2); arch("round", r[1], r[2]); } }
part("pub") {
  openings() {
    material(BRICK) { box([0, 0, -1], [D * 0.62, W, TOP]); box([D * 0.6, 0, -1], [D, W, 9]); }
    stand([0, W], [0, 0]) for (k = [0 : 2], r = ROWS) translate([1.5 + k * 2.55, 0, r[0]]) opening(r[3], r[1], r[2], depth = 0.15, fill = "sash-window", sides = STONE);
    stand([0, 0], [D, 0]) { for (x = [2, 7], r = ROWS) translate([x, 0, r[0]]) opening(r[3], r[1] + 0.1, r[2], depth = 0.15, fill = "sash-window", sides = STONE); for (x = [2, 4.5, 7, 10.5]) translate([x, 0, 0.9]) opening("segmental", 1.1, 2.1, rise = 0.25, depth = 0.25, fill = "sash-window", sides = STONE, ring = STONE, ring_width = 0.3, proud = 0.08); }
  }
  stand([0, W], [0, 0]) {
    for (k = [0 : 2], r = ROWS) translate([1.5 + k * 2.55, 0, r[0]]) dress(r);
    for (k = [0 : 2]) translate([1.5 + k * 2.55, 0, 7.45]) pediment(1.7, 0.45, "triangular", "white-paint", out = 0.25);
    // the shop front
    material("black-boards") { box([0.1, -0.35, 3.3], [W - 0.5, 0.1, 4.2]); box([0.1, -0.15, -0.5], [W - 0.5, 0.05, 0.7]); for (x = [0.1, 2.7, 5.2, 7.5]) box([x, -0.25, -0.5], [x + 0.35, 0.05, 3.4]); }
    material("window-glass") box([0.4, -0.08, 0.7], [W - 0.6, 0.02, 3.3]);
    for (x = [0.6, 4.3]) material("cream-paint") hull() { box([x, -0.2, 3.2], [x + 3, -0.1, 3.3]); box([x, -1.7, 2.3], [x + 3, -1.65, 2.35]); }
  }
  stand([0, 0], [D, 0]) { for (x = [2, 7], r = ROWS) translate([x, 0, r[0]]) dress(r); for (x = [2, 7]) translate([x, 0, 7.45]) pediment(1.8, 0.5, "triangular", STONE, out = 0.3); translate([4.5, 0, 5]) material("dark-red-brick") slab(0.01, 0.03) arch("round", 1.7, 7.6); translate([4.5, 0, 11.4]) material(STONE) slab(0.02, 0.15) difference() { arch("round", 2.4, 1.6); arch("round", 1.7, 1.25); } }
  for (z = [[4.5, 0.15, 0.3], [8.2, 0.06, 0.2], [11.3, 0.06, 0.2]]) material(STONE) box([-z[1], -z[1], z[0] - z[2]], [D * 0.62, W, z[0]]);
  material(STONE) for (q = [0 : 21]) box([-0.06, -0.06, q * 0.66], [q % 2 == 0 ? 0.7 : 0.4, q % 2 == 0 ? 0.4 : 0.7, q * 0.66 + 0.6]);
  cornice([[0, W], [0, 0], [D * 0.62, 0]], CORNICE, 0.5, 0.45, STONE, "brackets");
  cornice([[0, W], [0, 0], [D * 0.62, 0]], TOP + 0.1, 0.35, 0.4, STONE);
  material("lead") { box([0.1, 0.1, TOP], [D * 0.62 - 0.1, W - 0.1, TOP + 0.15]); box([D * 0.62, 0.1, 9], [D, W, 9.2]); }
}
