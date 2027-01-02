use <openheritage-1.scad>

// x runs east along the front of the houses and y north towards the garden. Zero is the foot of the door of Number 10.
// The plan is from OpenStreetMap, and the eaves and the roofs are from the laser survey of 2020. The doors and the windows
// are placed from photographs, with a policeman by the door and the roof as the rulers.
BLACK = "grey-paint"; // brick that is painted nearly black
RED = "old-red-brick";
CREAM = "cream-paint";
STONE = "portland-stone";
ROOF = 14.2; // top of the front wall
GARDEN = -2; // the garden is lower than the street
TEN = [-7.95, 10.5, 2.7, 6.2, 9.7]; // windows of the black front, without the doors
ALL = [-7.95, -5.3, -2.65, 0, 2.7, 6.2, 9.7];
ELEVEN = [-18, -15.8, -13.6, -11.4]; // of the front with the cream ground floor

module up(z) translate([0, 0, z]) children();
module sash(z, high, wide = 1.35, sides = BLACK) up(z) sash_window(wide, high, panes = [3, 2], depth = 0.16, sides = sides, sill = STONE);
module door(frame = true) opening("flat", 1.1, 2.15, depth = 0.5, fill = "black-iron", sides = CREAM);

// A door's surround of cream paint, with its hood on two brackets
module surround() material(CREAM) {
  for (s = [-1, 1]) {
    box([s * 0.8 - 0.24, -0.1, 0], [s * 0.8 + 0.24, 0.1, 3]);
    box([s * 0.86 - 0.12, -0.34, 2.75], [s * 0.86 + 0.12, 0.05, 3.3]);
    box([s * 0.86 - 0.12, -0.2, 2.45], [s * 0.86 + 0.12, 0.05, 2.75]);
  }
  box([-1.04, -0.12, 2.95], [1.04, 0.05, 3.32]);
  box([-1.25, -0.48, 3.32], [1.25, 0.05, 3.5]);
  box([-1.15, -0.36, 3.22], [1.15, 0.05, 3.33]);
}
// The fanlight, which is half a wheel of white bars
module fan() translate([0, 0, 2.2]) {
  material("window-glass") translate([0, 0.1, 0]) rotate([90, 0, 0]) linear_extrude(0.02) arch("round", 1.1, 0.55);
  material("white-paint") {
    for (a = [0 : 22.5 : 180]) translate([0, 0.05, 0]) rotate([0, -a, 0]) translate([0.14, 0, 0]) box([0, -0.02, -0.012], [0.38, 0.02, 0.012]);
    translate([0, 0.07, 0]) rotate([90, 0, 0]) linear_extrude(0.04) difference() { arch("round", 1.14, 0.57); translate([0, -0.01]) arch("round", 1.02, 0.52); }
  }
}
// The door of Number 10: six panels, a lion's head, a brass letter box and the two figures
module ten() translate([0, 0.48, 0]) {
  material("black-iron") for (x = [-0.26, 0.26]) for (z = [[0.15, 0.75], [0.95, 1.4], [1.5, 2]]) difference() {
    box([x - 0.2, -0.03, z[0]], [x + 0.2, 0, z[1]]);
    box([x - 0.16, -0.05, z[0] + 0.04], [x + 0.16, -0.012, z[1] - 0.04]);
  }
  material("gilding") { box([-0.13, -0.05, 1.05], [0.13, 0, 1.14]); translate([0, -0.06, 0.88]) sphere(r = 0.045, $fn = 10); }
  material("black-iron") { translate([0, -0.05, 1.42]) sphere(r = 0.075, $fn = 8); translate([0, -0.06, 1.3]) rotate([90, 0, 0]) difference() { cylinder(r = 0.07, h = 0.03, $fn = 12); translate([0, 0, -1]) cylinder(r = 0.045, h = 3, $fn = 12); } }
  material("fresh-white-paint") {
    box([-0.075, -0.045, 1.72], [-0.05, -0.02, 1.86]);
    translate([0.05, -0.02, 1.79]) rotate([90, 0, 0]) difference() { scale([0.75, 1, 1]) cylinder(r = 0.07, h = 0.025, $fn = 16); translate([0, 0, -1]) scale([0.65, 1, 1]) cylinder(r = 0.047, h = 3, $fn = 16); }
  }
  // the white step and the scraper
  material(STONE) box([-0.75, -0.95, -0.5], [0.75, 0.1, 0.1]);
}
module lantern(crown = false) {
  material("glass") cylinder(r1 = 0.13, r2 = 0.25, h = 0.48, $fn = 6);
  material("black-iron") {
    for (a = [0 : 60 : 300]) rotate([0, 0, a]) bar([0.13, 0, 0], [0.26, 0, 0.5], 0.03);
    translate([0, 0, -0.06]) cylinder(r = 0.15, h = 0.07, $fn = 6);
    translate([0, 0, 0.48]) turned([[0.32, 0], [0.3, 0.05], [0.12, 0.26], [0.13, 0.32], [0, 0.45]], 6);
  }
  if (crown) material("gilding") translate([0, 0, 0.85]) { cylinder(r1 = 0.1, r2 = 0.13, h = 0.1, $fn = 8); translate([0, 0, 0.14]) sphere(r = 0.09, $fn = 8); }
}
// The iron arch over the step, with the lamp
module lamp_arch() translate([0, -1.35, 0]) {
  material("black-iron") {
    for (s = [-1, 1]) {
      for (x = [0.95, 1.2]) bar([s * x, 0, 0], [s * x, 0, 2.5], 0.035);
      for (k = [0 : 5]) bar([s * 0.95, 0, 0.3 + k * 0.4], [s * 1.2, 0, 0.5 + k * 0.4], 0.025);
      for (r = [0.95, 1.2]) for (a = [0 : 15 : 75]) bar([s * r * cos(a), 0, 2.5 + 0.9 * r * sin(a)], [s * r * cos(a + 15), 0, 2.5 + 0.9 * r * sin(a + 15)], 0.035);
      // scrolls on the railings beside it
      translate([s * 1.5, 0, 1.75]) rotate([90, 0, 0]) difference() { cylinder(r = 0.22, h = 0.04, $fn = 14); translate([0, 0, -1]) cylinder(r = 0.17, h = 3, $fn = 14); }
    }
  }
  translate([0, 0, 2.95]) lantern(true);
}
module street_lamp(x, y, z = 0) translate([x, y, z]) {
  material("black-iron") turned([[0.2, -0.4], [0.2, 0.7], [0.12, 0.85], [0.09, 1], [0.07, 2.6], [0.05, 3.3]], 10);
  material("black-iron") bar([-0.35, 0, 2.9], [0.35, 0, 2.9], 0.04);
  translate([0, 0, 3.35]) scale(1.25) lantern();
}
module dormer_row(places, y, z, slope) for (x = places) translate([x, y, z]) dormer(1.15, 1.25, slope, walls = "white-paint", roof = "lead", kind = "flat", rise = 0.08) up(0.15) sash_window(0.85, 1, panes = [3, 1], sides = "white-paint");
module stack(x, y, z, size, high, pots = 5, brick = BLACK) translate([x, y, z]) chimney_stack(size, high, stone = brick, cap = "stepped", pots = pots, pot_height = 0.6);
// A roof with steep sides and a flat top, between two corners
module mansard(low, high, z, top, in, paint = "slate") material(paint) hull() {
  box([low[0], low[1], z - 0.05], [high[0], high[1], z]);
  box([low[0] + in, low[1] + in, top - 0.02], [high[0] - in, high[1] - in, top]);
}

part("number-10") {
  openings() {
    material(BLACK) {
      box([-9.75, 0, GARDEN - 1], [12.1, 14.9, ROOF]);
      box([-4, 14, GARDEN - 1], [0.6, 21, 13.8]);
      box([10, 14, GARDEN - 1], [18.8, 30, 13.6]);
      // the house behind, to the garden
      difference() { box([-12.1, 20.5, GARDEN - 1], [16, 38.3, 13.2]); box([3.5, 20, GARDEN], [9, 25, 20]); } // round a small court
    }
    for (x = ALL) { translate([x, 0, 0]) { sash(6.1, 2.6); sash(11, 1.9); } }
    for (x = [-7.95, -2.65, 2.7, 6.2, 9.7]) translate([x, 0, 0]) sash(1, 2.45);
    for (x = [-5.3, 0]) translate([x, 0, 0]) { door(); up(2.18) opening("round", 1.1, 0.56, depth = 0.5, fill = "window-glass", sides = CREAM); }
    for (x = [12, 15]) translate([x, 7.4, 0]) { }
    // the garden front and its ends, in even rows
    translate([0, 38.3, 0]) rotate([0, 0, 180]) for (x = [-13.5, -10, -6.5, -2.4, 1.1, 4.6, 8.1, 10.8]) translate([x, 0, 0]) { sash(-1.1, 2.6); sash(4, 3); sash(9.6, 2); }
    translate([-12.1, 29.5, 0]) rotate([0, 0, -90]) for (x = [-6, -2, 2, 6]) translate([x, 0, 0]) { sash(-1.1, 2.6); sash(4, 3); sash(9.6, 2); }
  }
  for (x = [-5.3, 0]) translate([x, 0, 0]) { surround(); translate([0, 0.25, 0]) fan(); }
  ten();
  lamp_arch();
  // the white band over the ground floor, and the coping
  material(CREAM) { box([-9.75, -0.06, 4.45], [12.1, 0.1, 4.8]); box([-9.75, -0.14, 13.55], [12.1, 0.1, 13.72]); }
  material(STONE) { difference() { box([-9.8, -0.08, ROOF - 0.05], [12.15, 14.95, ROOF + 0.07]); box([-9.4, 0.35, ROOF - 1], [11.8, 14.6, ROOF + 1]); } }
  mansard([-9.5, 0.9], [11.8, 14.3], ROOF - 0.4, 17.3, 2.8);
  dormer_row([-8, -4.8, -1.6, 1.6, 4.8, 8], 1.35, 14.3, 1.45);
  mansard([-12, 20.6], [1.5, 38.2], 13.1, 17.8, 6.5);
  mansard([-11.5, 28.5], [15.9, 38.2], 13.1, 16.6, 4.6);
  material("lead") difference() { box([-4, 20.6, 13], [15.9, 30, 13.25]); box([3.5, 20, 12], [9, 25, 20]); }
  material(STONE) cornice([[16, 38.3], [-12.1, 38.3], [-12.1, 20.5]], 13.2, 0.35, 0.35, STONE, "moulded");
  material("lead") { box([10.2, 14.5, 13.5], [18.6, 29.8, 13.75]); box([-3.8, 14.5, 13.7], [0.4, 21, 13.95]); }
  for (c = [[-9.3, 5], [-9.3, 10.5], [1.2, 6.5], [11.5, 5.5]]) stack(c[0], c[1], 14, [0.8, 2.6], 6.3);
  for (x = [-6, 4, 13]) stack(x, 29.5, 16.5, [2.4, 0.9], 4);
  for (x = [-5.5, 3.5]) material("white-paint") translate([x, 4.5, 17]) cylinder(r1 = 0.07, r2 = 0.04, h = 7, $fn = 8);
  // the pipe between the two houses
  material("grey-paint") translate([-9.7, -0.1, 0]) cylinder(r = 0.07, h = 13.5, $fn = 8);
}

part("number-11") {
  openings() {
    union() {
      material(BLACK) { box([-19.7, 0, 4.4], [-9.74, 14.9, ROOF - 0.3]); box([-23.3, 2.4, GARDEN - 1], [-19.6, 14.8, ROOF - 0.3]); box([-19.7, 0.3, GARDEN - 1], [-9.74, 14.9, 4.5]); }
      material(CREAM) box([-19.7, 0, -0.5], [-9.74, 0.4, 4.4]);
    }
    for (x = ELEVEN) translate([x, 0, 0]) { sash(6.1, 2.6, 1.05); sash(11, 1.9, 1.05); }
    for (x = [-18, -15.8, -11.4]) translate([x, 0, 0]) sash(1, 2.5, 1.05, CREAM);
    translate([-13.6, 0, 0]) door();
    translate([0, 14.9, 0]) rotate([0, 0, 180]) for (x = [11.5, 14.5, 17.5, 21]) translate([x, 0, 0]) { sash(-1.1, 2.6); sash(4, 3); sash(9.6, 2); }
  }
  translate([-13.6, 0, 0]) material(CREAM) { for (s = [-1, 1]) box([s * 0.8 - 0.18, -0.12, 0], [s * 0.8 + 0.18, 0.05, 3.1]); box([-1.1, -0.3, 3.1], [1.1, 0.05, 3.4]); }
  material(CREAM) { box([-19.75, -0.06, 4.35], [-9.74, 0.1, 4.7]); box([-19.75, -0.05, 9.4], [-9.74, 0.1, 9.65]); }
  cornice([[-19.7, 0], [-9.74, 0]], ROOF - 0.25, 0.2, 0.3, CREAM, "moulded");
  mansard([-23.1, 2.6], [-9.7, 14.5], ROOF - 0.6, 17.4, 2.6);
  dormer_row([-20, -17, -14, -11.2], 3.1, 14.1, 1.45);
  stack(-19.3, 7, 14, [0.9, 2.6], 5.5);
}

// The red house across the end of the street
part("number-12") {
  openings() {
    material(RED) { box([-42.6, -4, GARDEN - 1], [-23.3, 14.6, 12.6]); box([-42.55, -3.95, 12.5], [-23.35, 14.55, 13.1]); }
    translate([-23.3, -2.2, 0]) rotate([0, 0, 90]) { sash(5.1, 2.1, 1.15, RED); sash(8.9, 1.9, 1.15, RED); up(0.1) opening("round", 1.05, 2.6, depth = 0.3, fill = "black-iron", sides = "white-paint", ring = "white-paint", ring_width = 0.12); }
    translate([-23.3, 0.9, 0]) rotate([0, 0, 90]) { sash(5.1, 2.1, 1.15, RED); sash(8.9, 1.9, 1.15, RED); }
    for (x = [-25.6, -28.9, -32.2, -35.5, -38.8, -41.2]) { translate([x, -4, 0]) { sash(1.1, 2.3, 1.15, RED); sash(5.1, 2.1, 1.15, RED); sash(8.9, 1.9, 1.15, RED); } translate([x, 14.6, 0]) rotate([0, 0, 180]) { sash(1.1, 2.3, 1.15, RED); sash(5.1, 2.1, 1.15, RED); sash(8.9, 1.9, 1.15, RED); } }
    translate([-42.6, 5, 0]) rotate([0, 0, -90]) for (x = [-7, -3.5, 0, 3.5, 7]) translate([x, 0, 0]) { sash(1.1, 2.3, 1.15, RED); sash(5.1, 2.1, 1.15, RED); sash(8.9, 1.9, 1.15, RED); }
  }
  cornice([[-42.6, -4], [-23.3, -4], [-23.3, 14.6], [-42.6, 14.6]], 12.3, 0.18, 0.25, STONE, "moulded", closed = true);
  mansard([-42.3, -3.7], [-23.6, 14.3], 13, 17.8, 4.2);
  dormer_row([-26.5, -30.5, -34.5, -38.5], -2.9, 13.7, 1.15);
  for (c = [[-24.4, 8], [-41, 8]]) stack(c[0], c[1], 13, [0.9, 2.4], 5.5, brick = RED);
}

part("street") {
  // railings in front of the area, with a gap at each step
  for (r = [[-19.6, -14.5], [-12.7, -6.2], [-4.4, -1.2], [1.2, 12.1]]) {
    material(STONE) box([r[0], -1.5, -0.5], [r[1], -1.2, 0.22]);
    railings([[r[0], -1.35, 0.2], [r[1], -1.35, 0.2]], 1.35, gap = 0.15);
  }
  for (x = [-13.6, -5.3]) material(STONE) box([x - 0.8, -1.5, -0.5], [x + 0.8, 0, 0.1]);
  for (p = [[-10, -3.2, -0.05], [6, -3.2, -0.05], [33, -7.5, -0.4], [52, -8, -0.7], [22, -16, -0.3], [52, -17.5, -0.7]]) street_lamp(p[0], p[1], p[2]);
}

// The gates to Whitehall, put up in 1989, and the two guard huts behind them
part("gates") translate([79.2, -19.4, -0.8]) {
  for (y = [0.3, 2.9, 5.3, 8.6, 11.6]) material("black-iron") {
    box([-0.16, y - 0.16, -0.5], [0.16, y + 0.16, 3.7]);
    translate([0, y, 3.7]) turned([[0.24, 0], [0.24, 0.12], [0.1, 0.2], [0.16, 0.36], [0, 0.55]], 8);
  }
  railings([[0, 0.4], [0, 11.6]], 3.4, gap = 0.2, post = 2.9);
  material("black-iron") for (z = [0.25, 1.15, 2.75]) box([-0.05, 0.3, z], [0.05, 11.6, z + 0.09]);
}
module hut(low, high, top) {
  material("dark-green-paint") { box([low[0], low[1], -1.2], [high[0], high[1], top]); }
  material("window-glass") { box([low[0] - 0.02, low[1] + 0.3, 0.4], [high[0] + 0.02, high[1] - 0.3, 1.5]); box([low[0] + 0.4, low[1] - 0.02, 0.4], [high[0] - 0.4, high[1] + 0.02, 1.5]); }
  material("lead") hull() { box([low[0] - 0.3, low[1] - 0.3, top - 0.05], [high[0] + 0.3, high[1] + 0.3, top]); box([(low[0] * 2 + high[0]) / 3, (low[1] + high[1]) / 2 - 0.1, top + 1.1], [(low[0] + 2 * high[0]) / 3, (low[1] + high[1]) / 2 + 0.1, top + 1.12]); }
}
part("huts") { hut([60.1, -23], [66.3, -19.4], 2.1); }
