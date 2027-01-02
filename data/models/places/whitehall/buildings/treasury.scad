use <openheritage-1.scad>

// x runs along Great George Street, with Parliament Street at its east end, and y runs north to King Charles Street. The
// plan is from OpenStreetMap, and the roofs and the towers are from the laser surveys of 2018 and 2020. The levels of the
// fronts are read from photographs.
STONE = "portland-stone";
STRING = 9.6; // the two rusticated floors end here
CAPITAL = 18.6;
CORNICE = 21.9;
PARAPET = 23.3;
ROOF = 24;
$fn = 12;
function long(a, b) = norm(b - a);

// The main walls, without the towers and the blocks that stand forward of them
BODY = [
  [-8.2, -8.2], [-8.2, 84.4], [-65, 84.4], [-65, 80.4], [-130.5, 80.4], [-130.5, 84.2], [-206.3, 84.2], [-206.3, 82.9], [-211.3, 81.8], [-214.3, 78.8],
  [-215.3, 73.9], [-216.6, 73.9], [-216.6, 1.5], [-215.2, 1.5], [-214.1, -3.5], [-211.1, -6.5], [-206.2, -7.6], [-206.2, -8.5], [-130.4, -8.5], [-130.4, -4.3], [-65, -4.3], [-65, -8.3]
];
COURTS = [
  [[-151.2, 55.8], [-181.6, 55.7], [-181.4, 19.9], [-151.1, 20]],
  [[-56.6, 56.1], [-56.5, 20.4], [-23.8, 20.5], [-23.8, 56.2]],
  [[-65.1, 70.8], [-65, 56.9], [-67.8, 56.1], [-73.7, 63.6], [-79.8, 68.1], [-79.2, 70.8]],
  [[-67.8, 20.1], [-65, 19.4], [-65, 5.3], [-79, 5.3], [-79.7, 8.2], [-74, 12.4]],
  [[-127.9, 20], [-122.4, 13], [-115.7, 7.9], [-116.5, 5.2], [-130.4, 5.2], [-130.4, 19.1]],
  [[-115.8, 68.2], [-116.4, 70.8], [-130.5, 70.7], [-130.5, 57], [-127.9, 56.3], [-123.7, 61.8]]
];
MIDDLE = [-97.8, 37.5]; // of the round court
RADIUS = 25.5;

// The four rows of windows along a front, and the stonework round them
module rows_cut(a, b, n) stand(a, b) for (k = [0 : n - 1], r = [[1.3, 1.5, 2.7], [5.4, 1.5, 1.9], [10.5, 1.5, 2.9], [15.2, 1.4, 2.1]])
  translate([(k + 0.5) * long(a, b) / n, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.35, fill = "sash-window", sides = STONE);
// rich: a pointed or curved hood over each tall window. columns: a half column between every two windows
module rows(a, b, n, columns = false) stand(a, b) for (k = [0 : n - 1]) translate([(k + 0.5) * long(a, b) / n, 0, 0]) {
  material(STONE) {
    for (s = [-1, 1]) box([s * 1.05 - 0.17, -0.2, 10.3], [s * 1.05 + 0.17, 0.05, 13.5]);
    box([-1.4, -0.35, 10], [1.4, 0.05, 10.35]); box([-1.45, -0.35, 13.5], [1.45, 0.05, 13.75]); box([-0.95, -0.15, 15], [0.95, 0.05, 15.2]);
    box([-1, -0.12, 4.05], [1, 0.05, 4.45]);
  }
  translate([0, 0, 13.75]) pediment(2.7, 0.65, k % 2 == 0 ? "triangular" : "curved", STONE, out = 0.35);
  if (columns && k > 0) translate([-long(a, b) / n / 2, -0.15, STRING + 0.4]) column(CAPITAL - STRING - 0.4, 0.5, "ionic", STONE, sides = 8);
}
module plain_cut(a, b, n) stand(a, b) for (k = [0 : n - 1], r = [[1.3, 1.3, 2.4], [5.4, 1.3, 2], [10.2, 1.3, 2.6], [15.2, 1.3, 2.1]])
  translate([(k + 0.5) * long(a, b) / n, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.25, fill = "sash-window", sides = STONE);

// A moulding all the way round an outline
module band(path, top, out, high) material(STONE) translate([0, 0, top - high]) linear_extrude(high) difference() {
  offset(delta = out) polygon(path); offset(delta = -0.3) polygon(path);
}
module main_cornice(path) { band(path, CORNICE, 1, 0.4); band(path, CORNICE - 0.4, 0.55, 0.45); band(path, CAPITAL + 0.5, 0.25, 0.5); }
function square_at(at, r) = [at + [-r, -r], at + [r, -r], at + [r, r], at + [-r, r]];
module sides(r) for (a = [0 : 90 : 270]) rotate(a) translate([0, -r, 0]) children();

// The lower part of every tower: pairs of pilasters at the corners and one window to a floor
module tower_foot(at, r = 4.4) translate(at) {
  openings() {
    material(STONE) box([-r, -r, -1], [r, r, CORNICE]);
    sides(r) {
      translate([0, 0, 1.2]) opening("round", 1.9, 4.3, depth = 0.5, fill = "sash-window", sides = STONE, ring = STONE, ring_width = 0.5, proud = 0.12);
      translate([0, 0, 6.6]) opening("flat", 1.4, 1.8, depth = 0.35, fill = "sash-window", sides = STONE);
      translate([0, 0, 10.8]) opening("flat", 1.6, 3, depth = 0.35, fill = "sash-window", sides = STONE);
      translate([0, 0, 15.6]) opening("flat", 1.3, 1.9, depth = 0.35, fill = "sash-window", sides = STONE);
    }
  }
  sides(r) {
    for (s = [-1, 1], x = [0.5, 1.65]) translate([s * (r - x), 0, STRING + 0.4]) pilaster(0.95, CAPITAL - STRING - 0.4, "doric", STONE, 0.3);
    translate([0, 0, 14.1]) pediment(2.9, 0.75, "triangular", STONE, out = 0.4);
    material(STONE) box([-1.4, -0.3, 10.4], [1.4, 0.05, 10.75]);
  }
  band(square_at([0, 0], r), STRING + 0.3, 0.25, 0.7);
  main_cornice(square_at([0, 0], r + 0.1));
}

// A balustrade drawn as a pattern on a plain wall, with a rail over it
module parapet(a, b, high) stand(a, b) { material("balustrade") box([0, -0.12, 0], [long(a, b), 0.12, high - 0.2]); material(STONE) { box([0, -0.2, high - 0.2], [long(a, b), 0.2, high]); for (k = [0 : ceil(long(a, b) / 4.6)]) translate([k * long(a, b) / ceil(long(a, b) / 4.6), 0, 0]) box([-0.3, -0.18, 0], [0.3, 0.18, high]); } }

// A square tower at a corner of the building, with four stout turrets on top
module corner_tower(at, top = 31.6) translate(at) {
  tower_foot([0, 0]);
  openings() {
    material(STONE) box([-4, -4, CORNICE - 0.5], [4, 4, top]);
    sides(4) translate([0, 0, CORNICE + 1.9]) opening("round", 1.9, 4.6, depth = 0.5, fill = "sash-window", sides = STONE, ring = STONE, ring_width = 0.55, proud = 0.15);
  }
  band(square_at([0, 0], 4), CORNICE + 1.3, 0.3, 1.4);
  sides(4) for (s = [-1, 1], x = [0.5, 1.5]) translate([s * (4 - x), 0, CORNICE + 1.3]) pilaster(0.7, top - CORNICE - 2, "ionic", STONE, 0.22);
  cornice(square_at([0, 0], 4), top + 0.2, 0.7, 0.6, STONE, closed = true);
  for (x = [-1, 1], y = [-1, 1]) translate([x * 3.35, y * 3.35, top]) material(STONE) { box([-0.85, -0.85, 0], [0.85, 0.85, 2.2]); box([-1.05, -1.05, 2.2], [1.05, 1.05, 2.5]); box([-0.6, -0.6, 2.5], [0.6, 0.6, 2.85]); }
  translate([0, 0, top + 0.1]) sides(3.6) parapet([-2.4, 0], [2.4, 0], 1.5);
}

// One of the two domed towers on Great George Street
module domed_tower(at) translate(at) {
  tower_foot([0, 0]);
  translate([0, 0, CORNICE]) {
    material(STONE) { box([-3.9, -3.9, -0.5], [3.9, 3.9, 3.4]); }
    sides(3.9) translate([0, -0.05, 0.9]) material("shadow") slab(0.05, 0.06) translate([0, 0.9]) circle(r = 0.55, $fn = 16);
    band(square_at([0, 0], 3.9), 3.6, 0.35, 0.4);
    // a storey with a window in each side and columns at the corners
    translate([0, 0, 3.5]) {
      openings() {
        material(STONE) rotate(22.5) cylinder(r = 3.5, h = 7.2, $fn = 8);
        for (a = [0 : 45 : 315]) rotate(a) translate([0, -3.5 * cos(22.5), 0.9]) opening("flat", a % 90 == 0 ? 1.7 : 0.9, 4.2, depth = 0.4, fill = a % 90 == 0 ? "sash-window" : STONE, sides = STONE);
      }
      for (a = [45 : 90 : 315], d = [-16, 0, 16]) rotate(a + d) translate([0, -4, 0.3]) column(6, 0.36, "ionic", STONE, sides = 10);
      material(STONE) { rotate(22.5) translate([0, 0, 6.3]) cylinder(r = 4.5, h = 0.5, $fn = 8); rotate(22.5) translate([0, 0, 6.8]) cylinder(r = 4.8, h = 0.5, $fn = 8); }
    }
    // the open bell stage, held by scrolls with urns on them
    translate([0, 0, 10.7]) {
      openings() {
        material(STONE) rotate(22.5) cylinder(r = 2.95, h = 6, $fn = 8);
        sides(2.95 * cos(22.5)) translate([0, 0, 0.7]) opening("round", 1.5, 4, depth = 0.6, fill = "shadow", sides = STONE, ring = STONE, ring_width = 0.25);
      }
      for (a = [45 : 90 : 315]) rotate(a) {
        material(STONE) hull() { translate([-0.35, -4, 0]) cube([0.7, 1.4, 1.5]); translate([-0.35, -2.9, 0]) cube([0.7, 0.4, 3.4]); }
        translate([0, -3.6, 1.5]) material(STONE) turned([[0.35, 0], [0.18, 0.3], [0.42, 0.8], [0.15, 1.3], [0.22, 1.6], [0.04, 2.2]], 8);
      }
      material(STONE) rotate(22.5) translate([0, 0, 5.7]) cylinder(r1 = 3.2, r2 = 3.6, h = 0.6, $fn = 8);
      // round holes under the dome
      material(STONE) rotate(22.5) translate([0, 0, 6.2]) cylinder(r = 2.75, h = 2.2, $fn = 8);
      for (a = [0 : 45 : 315]) rotate(a) translate([0, -2.75 * cos(22.5), 7.3]) { material("shadow") slab(0.02, 0.05) circle(r = 0.55, $fn = 14); material(STONE) slab(0.02, 0.12) difference() { circle(r = 0.78, $fn = 14); circle(r = 0.55, $fn = 14); } }
      material(STONE) rotate(22.5) translate([0, 0, 8.3]) cylinder(r = 3.05, h = 0.4, $fn = 8);
      translate([0, 0, 8.7]) material(STONE) turned([[2.6, 0], [2.3, 1], [2.05, 1.3], [1.9, 2.2], [1.3, 3], [0.55, 3.4], [0.5, 4], [0.7, 4.3], [0.5, 4.8], [0.08, 5.6]], 16);
    }
  }
}

// A block that stands forward in the middle of a front, with columns, a pediment and an attic storey
module centre(a, b, n, out) stand(a, b) translate([long(a, b) / 2, 0, 0]) {
  w = n * 3.5;
  openings() {
    material(STONE) box([-w / 2, -out, -1], [w / 2, 3, STRING]);
    for (k = [0 : n - 1]) translate([(k - (n - 1) / 2) * 3.5, -out, 0]) {
      if (k == (n - 1) / 2) opening("round", 2.3, 4.9, depth = 0.8, fill = "black-boards", sides = STONE, ring = STONE, ring_width = 0.5, proud = 0.2);
      else translate([0, 0, 1.3]) opening("flat", 1.4, 2.7, depth = 0.35, fill = "sash-window", sides = STONE);
      translate([0, 0, 5.9]) opening("flat", 1.4, 1.7, depth = 0.35, fill = "sash-window", sides = STONE);
    }
  }
  for (k = [0 : n]) translate([(k - n / 2) * (3.5 - 0.3), 0.75 - out, STRING]) column(CAPITAL - STRING, 0.62, "corinthian", STONE, sides = 10);
  material(STONE) { box([-w / 2, -out, CAPITAL], [w / 2, 0.5, CORNICE - 0.3]); box([-w / 2 - 0.3, -out - 0.25, STRING - 0.4], [w / 2 + 0.3, 0, STRING + 0.15]); }
  cornice([[-w / 2, 0], [-w / 2, -out], [w / 2, -out], [w / 2, 0]], CORNICE, 0.9, 0.6, STONE, "brackets");
  translate([0, -out, CORNICE]) pediment(w + 1.4, 4, "triangular", STONE, out = 0.9, deep = 0.3);
  translate([0, -out - 0.1, CORNICE + 0.9]) material(STONE) for (s = [-1 : 1]) translate([s * w * 0.19, 0, 0.5 - abs(s) * 0.2]) scale([1.6, 0.35, 1 - abs(s) * 0.35]) sphere(r = 1, $fn = 10);
}
module attic(from, to, top, urns = []) {
  material(STONE) box([from[0], from[1], ROOF - 2], [to[0], to[1], top]);
  cornice([from, [to[0], from[1]], to, [from[0], to[1]]], top + 0.1, 0.5, 0.5, STONE, closed = true);
  for (u = urns) translate([u[0], u[1], top]) material(STONE) { box([-0.4, -0.4, 0], [0.4, 0.4, 0.7]); translate([0, 0, 0.7]) turned([[0.35, 0], [0.15, 0.25], [0.42, 0.8], [0.15, 1.2], [0.2, 1.4], [0.04, 1.9]], 8); }
}

part("walls") {
  openings() {
    material(STONE) difference() {
      translate([0, 0, -1]) linear_extrude(ROOF + 0.9) polygon(BODY);
      for (c = COURTS) translate([0, 0, -2]) linear_extrude(40) polygon(c);
      translate([MIDDLE[0], MIDDLE[1], -2]) cylinder(r = RADIUS, h = 40, $fn = 48);
      translate([MIDDLE[0], MIDDLE[1], 19.4]) cylinder(r = RADIUS + 3, h = 20, $fn = 48);
    }
    rows_cut([-8.2, -1.4], [-8.2, 25.4], 5); rows_cut([-8.2, 51], [-8.2, 77.9], 5);
    rows_cut([-64.9, -8.3], [-14.8, -8.2], 11); rows_cut([-180.5, -8.5], [-130.4, -8.5], 11); rows_cut([-206, -8.5], [-189.2, -8.5], 4);
    rows_cut([-121.7, -4.3], [-106.5, -4.3], 3); rows_cut([-88.8, -4.3], [-73.6, -4.3], 3);
    rows_cut([-15, 84.4], [-65, 84.4], 11); rows_cut([-73.8, 80.4], [-121.9, 80.4], 11); rows_cut([-130.5, 84.2], [-180.7, 84.2], 11); rows_cut([-189.3, 84.2], [-206.3, 84.2], 4);
    rows_cut([-216.6, 73.9], [-216.6, 50.5], 5); rows_cut([-216.6, 24.9], [-216.6, 1.5], 5);
    for (c = [COURTS[0], COURTS[1]], i = [0 : 3]) plain_cut(i == 9 ? c[0] : c[(i + 1) % 4], c[i], 6);
    for (a = [0 : 12 : 348]) translate(MIDDLE) rotate(a) translate([0, RADIUS, 0]) for (r = [[1.2, 1.9, 3.6], [6.2, 1.5, 2], [10.4, 1.5, 2.8], [15, 1.4, 2]])
      translate([0, 0, r[0]]) opening(r[0] < 2 ? "round" : "flat", r[1], r[2], depth = 0.4, fill = "sash-window", sides = STONE);
  }
  band(BODY, STRING + 0.3, 0.25, 0.7); band(BODY, 0.9, 0.2, 1.8); band(BODY, 4.9, 0.1, 0.35);
  main_cornice(BODY);
  for (z = [5.2, 9.6, 18.4, 19.4]) translate([MIDDLE[0], MIDDLE[1], z - 0.4]) material(STONE) difference() { cylinder(r = RADIUS + 0.3, h = 0.4, $fn = 48); translate([0, 0, -1]) cylinder(r = RADIUS - 0.35, h = 3, $fn = 48); }
}

part("fronts") {
  rows([-8.2, -1.4], [-8.2, 25.4], 5, true); rows([-8.2, 51], [-8.2, 77.9], 5, true);
  rows([-64.9, -8.3], [-14.8, -8.2], 11); rows([-180.5, -8.5], [-130.4, -8.5], 11); rows([-206, -8.5], [-189.2, -8.5], 4);
  rows([-121.7, -4.3], [-106.5, -4.3], 3, true); rows([-88.8, -4.3], [-73.6, -4.3], 3, true);
  
  // the balustrade along the top
  for (w = [[[-8, -1], [-8, 25]], [[-8, 51.4], [-8, 77.5]], [[-64.5, -8], [-15.2, -8]], [[-180, -8.2], [-130.8, -8.2]], [[-206, -8.2], [-189.6, -8.2]], [[-15.4, 84.1], [-64.6, 84.1]], [[-131, 84], [-180, 84]]])
    translate([0, 0, CORNICE]) parapet(w[0], w[1], 1.4);
}

part("centres") {
  // Parliament Street, then Great George Street
  openings() {
    material(STONE) box([-16.8, 25.4, -1], [-6.4, 51, CORNICE]);
    stand([-6.4, 25.4], [-6.4, 51]) { for (x = [2, 23.6], r = [[1.3, 1.4, 2.7], [5.4, 1.4, 1.9], [10.5, 1.5, 2.9], [15.2, 1.4, 2.1]]) translate([x, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.35, fill = "sash-window", sides = STONE);
      for (k = [-2 : 2], r = [[10.5, 1.5, 3.4], [15.4, 1.4, 1.9]]) translate([12.8 + k * 3.2, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.35, fill = "sash-window", sides = STONE); }
  }
  main_cornice([[-16.8, 25.4], [-6.4, 25.4], [-6.4, 51], [-16.8, 51]]);
  centre([-6.4, 25.4], [-6.4, 51], 5, 1.9);
  attic([-15.5, 25.8], [-7.2, 50.6], 28.2, [for (y = [26.3, 31, 35.6, 40.8, 45.4, 50.1]) [-7.8, y]]);
  centre([-106.4, -4.9], [-88.8, -4.9], 5, 1.4);
  openings() {
    material(STONE) box([-106.6, -5.2, -1], [-88.7, 0, CORNICE]);
    stand([-106.6, -5.2], [-88.7, -5.2]) for (k = [-2 : 2], r = [[10.5, 1.5, 3.4], [15.4, 1.4, 1.9]]) translate([8.95 + k * 3.2, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.35, fill = "sash-window", sides = STONE);
  }
  attic([-119, -4], [-75, 2.4], 27, [for (x = [-118, -107, -97.6, -88, -76]) [x, -3.4]]);
  attic([-119, 73.6], [-75, 80], 27);
  // the blocks to the park, half hidden by the trees there
  material(STONE) box([-220.3, 28.9, -1], [-216, 46.5, CORNICE]);
  main_cornice([[-220.3, 28.9], [-216, 28.9], [-216, 46.5], [-220.3, 46.5]]);
  stand([-220.3, 46.5], [-220.3, 28.9]) for (k = [0 : 4]) translate([1.9 + k * 3.45, 0, 0]) for (r = [[1.3, 1.5, 2.7], [5.4, 1.5, 1.9], [10.5, 1.5, 2.9], [15.2, 1.4, 2.1]]) translate([-r[1] / 2, -0.04, r[0]]) material("sash-window") cube([r[1], 0.06, r[2]]);
}

part("towers") {
  corner_tower([-10.4, -5.8]);
  corner_tower([-10.6, 82.2]);
  corner_tower([-184.9, -6.2]);
  corner_tower([-185, 81.8]);
  domed_tower([-69.2, -5.9]);
  domed_tower([-126.1, -6]);
  for (x = [-69.4, -126.2]) { tower_foot([x, 82]); attic([x - 3.9, 78.1], [x + 3.9, 85.9], 28); }
}

part("roofs") {
  material("lead") difference() {
    translate([0, 0, ROOF - 0.1]) linear_extrude(0.25) offset(delta = -0.6) polygon(BODY);
    for (c = COURTS) translate([0, 0, 0]) linear_extrude(40) offset(delta = 0.2) polygon(c);
    translate([MIDDLE[0], MIDDLE[1], 0]) cylinder(r = RADIUS + 3.1, h = 40, $fn = 48);
  }
  material("lead") translate([MIDDLE[0], MIDDLE[1], 19.3]) difference() { cylinder(r = RADIUS + 3, h = 0.2, $fn = 48); translate([0, 0, -1]) cylinder(r = RADIUS + 0.1, h = 3, $fn = 48); }
  // the plant rooms and the newer storeys
  for (b = [[-201, 23, -188.5, 53, 27.6], [-202.5, 2, -184, 23, 25.3], [-202.5, 53, -184, 74, 25.5], [-150.5, 7, -132, 61, 25.2]]) material("weathered-lead") box([b[0], b[1], ROOF - 0.1], [b[2], b[3], b[4]]);
  for (b = [[-161, 64, -134, 76], [-161, 1, -134, 13], [-59, 65, -41, 76], [-34, 65, -17, 76], [-23, 48, -16.9, 58]])
    { material("weathered-lead") box([b[0], b[1], ROOF - 0.1], [b[2], b[3], 27]); }
  for (c = [[-27, 82, 0], [-36, 82, 0], [-45, 82, 0], [-55, 82, 0], [-145, 82, 0], [-154, 82, 0], [-164, 82, 0], [-173, 82, 0], [-27, -4.5, 0], [-36, -4.5, 0], [-45, -4.5, 0], [-55, -4.5, 0], [-145, -4.5, 0], [-155, -4.5, 0], [-165, -4.5, 0], [-173, -4.5, 0]])
    translate([c[0], c[1], ROOF]) chimney_stack([2.6, 1.3], 2.4, STONE, cap = "slab", pots = 0);
}
