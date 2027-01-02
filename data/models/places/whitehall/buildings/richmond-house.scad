use <openheritage-1.scad>

// x runs back from Whitehall and y runs north. The plan is from OpenStreetMap and the roofs are from the laser surveys of 2018
// and 2020. The front to Whitehall and the terrace are read from photographs; the back and the courts are a guess.
STONE = "ashlar";
PORTLAND = "portland-stone";
BRICK = "yellow-brick";
$fn = 12;
module sashes(a, b, n, rows, fill = "casement-window", sides = STONE) stand(a, b) for (k = [0 : n - 1], r = rows) translate([(k + 0.5) * norm(b - a) / n, 0, r[0]]) opening("flat", r[1], r[2], depth = 0.2, fill = fill, sides = sides);

// An eight-sided brick shaft striped with stone, on a stone foot, with tall slots at the top
module shaft(x, y, r, top, foot = 5.8) translate([x, y, 0]) rotate(22.5) {
  material(STONE) { translate([0, 0, -1]) cylinder(r = r + 0.3, h = foot, $fn = 8); translate([0, 0, foot - 1]) cylinder(r1 = r + 0.3, r2 = r, h = 1, $fn = 8); }
  n = floor((top - foot - 3.6) / 1.05);
  for (k = [0 : n - 1]) translate([0, 0, foot + k * 1.05]) { material(BRICK) cylinder(r = r, h = 0.72, $fn = 8); material(STONE) translate([0, 0, 0.72]) cylinder(r = r + 0.02, h = 0.33, $fn = 8); }
  z = foot + n * 1.05;
  translate([0, 0, z]) {
    material("shadow") cylinder(r = r * 0.82, h = top - z, $fn = 8);
    for (a = [0 : 45 : 315]) rotate(a) material(BRICK) translate([r - 0.28, 0, 0]) cylinder(r = 0.3, h = top - z, $fn = 6);
    for (a = [22.5 : 45 : 337.5]) rotate(a) material(BRICK) translate([r * 0.9 - 0.12, -0.09, 0]) cube([0.16, 0.18, top - z]);
    for (q = [1.2, top - z - 0.35]) translate([0, 0, q]) material(STONE) cylinder(r = r + 0.05, h = 0.35, $fn = 8);
  }
}
module striped(from, to, foot = 4.5) {
  material(STONE) box([from[0], from[1], -1], [to[0], to[1], foot]);
  material(BRICK) box([from[0], from[1], foot], to);
  material(STONE) for (z = [foot + 1.6 : 2.1 : to[2] - 0.5]) difference() { box([from[0] - 0.02, from[1] - 0.02, z], [to[0] + 0.02, to[1] + 0.02, z + 0.35]); box([from[0] + 0.3, from[1] + 0.3, z - 1], [to[0] - 0.3, to[1] - 0.3, z + 2]); }
}
ROWS = [[1.2, 1.5, 2.1], [5, 1.5, 2.1], [8.7, 1.5, 2.1], [12.4, 1.5, 2]];

part("whitehall-front") {
  // the wall behind the shafts
  stand([17, 70], [17, 46]) {
    openings() {
      material(STONE) box([0, 0, -1], [24, 11, 15.6]);
      for (x = [7.3, 14.8]) { translate([x, 0, 0]) opening("flat", 5.2, 3.9, depth = 1.2, fill = "window-glass", sides = STONE); for (k = [-1.5 : 1 : 1.5]) translate([x + k * 0.72, 0, 12.3]) opening("flat", 0.5, 1.7, depth = 0.3, fill = "window-glass", sides = STONE); for (s = [-1, 1]) for (z = [5, 12.3]) translate([x + s * 2.35, 0, z]) opening("flat", 0.7, z == 5 ? 6.3 : 1.7, depth = 0.3, fill = "window-glass", sides = STONE); }
      translate([20.2, 0, 0]) opening("flat", 2, 3.6, depth = 0.8, fill = "black-iron", sides = STONE);
      for (k = [0 : 4], z = [[5, 5.2], [11.4, 3]]) translate([19.2 + k * 0.5, 0, z[0]]) opening("flat", 0.24, z[1], depth = 0.4, fill = "shadow", sides = STONE);
    }
    // two great bay windows over the doors
    for (x = [7.3, 14.8]) translate([x, 0, 0]) {
      bay = [[-2.1, 0.1], [-2.1, -0.2], [-1.3, -1.35], [1.3, -1.35], [2.1, -0.2], [2.1, 0.1]];
      material(STONE) { translate([0, 0, 4.7]) linear_extrude(0.9) polygon(bay); hull() { translate([0, 0, 4.7]) linear_extrude(0.05) polygon(bay); translate([0, 0, 3.9]) linear_extrude(0.05) polygon([for (p = bay) [p[0] * 0.7, p[1] * 0.5]]); } translate([0, 0, 10.9]) linear_extrude(0.9) polygon(bay); translate([0, 0, 11.6]) linear_extrude(0.3) offset(delta = 0.12) polygon(bay); }
      material("blue-glass") translate([0, 0, 5.5]) linear_extrude(5.5) offset(delta = -0.16) polygon(bay);
      material(STONE) { for (p = [bay[1], bay[2], bay[3], bay[4]]) translate([p[0], p[1], 5.5]) cylinder(r = 0.15, h = 5.5, $fn = 6); for (k = [-1 : 1]) box([k * 0.65 - 0.06, -1.4, 5.5], [k * 0.65 + 0.06, -1.15, 11]); box([-1.3, -1.36, 8.1], [1.3, -1.15, 8.25]); }
      material("dark-bronze") for (s = [-1, 1]) translate([s * 0.1, 0.5, 0]) cylinder(r = 1, h = 2.9, $fn = 16);
    }
    // the glass top storey under a lead roof
    material("window-glass") box([0, 0.9, 15.4], [24, 11, 17.7]);
    for (k = [0 : 15]) material(STONE) hull() { box([k * 1.6 - 0.12, 0.7, 15.5], [k * 1.6 + 0.12, 1, 15.6]); box([k * 1.6 - 0.12, 0, 17.6], [k * 1.6 + 0.12, 1, 17.8]); }
    material("weathered-lead") hull() { box([0, -0.2, 17.8], [24, 11.2, 17.95]); box([0, 2.5, 19.4], [24, 8.5, 19.5]); }
  }
  shaft(16.4, 66.6, 1.45, 20.2); shaft(16.4, 58.95, 1.45, 20.2); shaft(16.4, 51.45, 1.4, 20.6);
  shaft(12.4, 43.6, 1.7, 22.2); shaft(14.6, 45.9, 1.7, 22.2); shaft(15, 43, 1.9, 21.5);
  material("white-paint") translate([11.2, 46.6, 9]) cylinder(r = 0.1, h = 15, $fn = 6);
}

part("back") {
  openings() {
    union() {
      striped([15, 0, -1], [28.3, 28, 15.4]); striped([17, 27.5, -1], [30, 46.5, 18.6]); striped([28.5, 37, -1], [41, 49.5, 18.6]);
      striped([27.5, 13.8, -1], [38.6, 24, 15.2]); striped([53.2, 47.5, -1], [65, 70, 18.6]); striped([17, 46, -1], [30.6, 70, 15.6]);
    }
    sashes([15, 27.5], [15, 2], 7, ROWS); sashes([65, 51], [65, 69], 5, ROWS); sashes([53.2, 69], [53.2, 48], 6, ROWS); sashes([30.6, 50], [30.6, 69], 5, [for (k = [0 : 2]) ROWS[k]]);
    sashes([38.6, 15], [38.6, 24], 3, ROWS); sashes([29, 37], [41, 37], 3, ROWS); sashes([41, 49.5], [31, 49.5], 3, ROWS); sashes([28.3, 0], [28.3, 13], 4, ROWS); sashes([27.5, 24], [38, 24], 0, ROWS); sashes([17, 44], [17, 28.5], 0, ROWS);
  }
  for (r = [[15, 0, 28.3, 28, 15.4, 17.5], [17, 27.5, 30, 46.5, 18.6, 21], [28.5, 37, 41, 49.5, 18.6, 20], [27.5, 13.8, 38.6, 24, 15.2, 17], [53.2, 47.5, 65, 70, 18.6, 20.8]])
    material("weathered-lead") hull() { box([r[0] - 0.3, r[1] - 0.3, r[4]], [r[2] + 0.3, r[3] + 0.3, r[4] + 0.2]); box([r[0] + 3.5, r[1] + 3.5, r[5] - 0.1], [r[2] - 3.5, r[3] - 3.5, r[5]]); }
  shaft(15.4, -0.6, 2, 22.4); shaft(18.8, -0.8, 2, 22.4); shaft(41.3, 38.6, 1.9, 22.3); shaft(44.4, 38.3, 1.9, 22.3); shaft(36.6, 12.8, 1.9, 22.3); shaft(40.3, 12, 1.9, 22.3); shaft(60, 49, 1.9, 22.3); shaft(63.4, 48.6, 1.9, 22.3);
  material("weathered-lead") hull() { box([18.5, 46, 15.5], [30, 71, 16]); box([21.5, 46, 20.2], [25, 76, 20.4]); }
  // the low buildings in the courts
  for (b = [[31, 44.5, 59, 59.5], [36, 22.5, 44.5, 37.3], [27, 6, 37.5, 13]]) { material(STONE) box([b[0], b[1], -1], [b[2], b[3], 5.5]); material("lead") box([b[0] - 0.1, b[1] - 0.1, 5.5], [b[2] + 0.1, b[3] + 0.1, 5.75]); }
}

// The row of houses of the 1820s, kept as the north side of the new building
L = 77;
AT = [for (k = [0 : 23]) 1.65 + k * 3.2];
function fine(k) = k < 3 || k > 20 || (k > 8 && k < 15);
part("richmond-terrace") translate([2.6, 86, 0]) rotate(-3.4) {
  openings() {
    union() {
      material(PORTLAND) { box([0, -15.5, -1], [L, 0, 4.6]); box([0, -22, -1], [11, -15, 4.6]); box([L - 11, -19, -1], [L, -15, 4.6]); }
      material(BRICK) { box([0, -15.5, 4.6], [L, 0, 13]); box([0, -22, 4.6], [11, -15, 13]); box([L - 11, -19, 4.6], [L, -15, 13]); }
    }
    stand([L, 0], [0, 0]) for (k = [0 : 23]) translate([L - AT[k], 0, 0]) {
      if (k % 3 == 2) opening("round", 1.5, 3.5, depth = 0.35, fill = "black-boards", sides = PORTLAND); else translate([0, 0, 0.9]) opening("round", 1.45, 2.6, depth = 0.25, fill = "sash-window", sides = PORTLAND);
      translate([0, 0, 4.9]) opening("flat", 1.4, 3.3, depth = 0.15, fill = "sash-window", sides = BRICK); translate([0, 0, 9.8]) opening("flat", 1.35, 2, depth = 0.15, fill = "sash-window", sides = BRICK);
    }
    stand([0, 0], [0, -22]) for (k = [0 : 5]) translate([1.9 + k * 3.65, 0, 0]) { translate([0, 0, 0.9]) opening("round", 1.45, 2.6, depth = 0.25, fill = "sash-window", sides = PORTLAND); translate([0, 0, 4.9]) opening("flat", 1.4, 3.3, depth = 0.15, fill = "sash-window", sides = BRICK); translate([0, 0, 9.8]) opening("flat", 1.35, 2, depth = 0.15, fill = "sash-window", sides = BRICK); }
    sashes([L, -19], [L, 0], 5, [[0.9, 1.4, 2.6], [4.9, 1.4, 3.3], [9.8, 1.35, 2]], "sash-window", BRICK); sashes([0, -22], [11, -22], 3, [[0.9, 1.4, 2.6], [4.9, 1.4, 3.3], [9.8, 1.35, 2]], "sash-window", BRICK);
    sashes([L - 11, -19], [L, -19], 3, [[0.9, 1.4, 2.6], [4.9, 1.4, 3], [9.8, 1.35, 2]], "sash-window", BRICK);
  }
  stand([L, 0], [0, 0]) {
    for (k = [0 : 23]) translate([L - AT[k], 0, 0]) { material(PORTLAND) { box([-0.95, -0.15, 9.55], [0.95, 0.05, 9.75]); box([-0.9, -0.1, 11.8], [0.9, 0.05, 12]); } if (fine(k) && fine(k + 1) && k < 23) translate([-1.6, -0.25, 4.7]) column(8.3, 0.48, "ionic", BRICK, sides = 12); }
    translate([0, 0, 4.65]) railings([[0.2, -0.95], [L - 0.2, -0.95]], 0.85, gap = 0.3, post = 3.2, heads = "none");
    railings([[1, -2], [L - 1, -2]], 1.2, gap = 0.25);
    translate([L - 38.5, 0, 14.6]) pediment(19.5, 2.4, "triangular", PORTLAND, out = 0.6, deep = 0.5);
  }
  material(PORTLAND) { for (b = [[0, -15.5, L], [0, -22, 11], [L - 11, -19, L]]) { box([b[0] - 0.2, b[1] - 0.2, 4.3], [b[2] + 0.2, 1.05, 4.62]); box([b[0] - 0.15, b[1] - 0.15, 12.9], [b[2] + 0.15, 0.15, 14.2]); box([b[0] - 0.7, b[1] - 0.5, 14.2], [b[2] + 0.7, 0.7, 14.6]); } }
  translate([0, 0, 14.6]) { balustrade([[11, 0], [28, 0]], 1.3, PORTLAND, pier = 3.2, gap = 0.4, kind = "square"); balustrade([[49, 0], [L - 9.5, 0]], 1.3, PORTLAND, pier = 3.2, gap = 0.4, kind = "square"); material(PORTLAND) { box([0, -22, 0], [0.4, 0, 1.3]); box([0, -0.4, 0], [11, 0, 1.3]); box([L - 9.5, -0.4, 0], [L, 0, 1.3]); box([L - 0.4, -19, 0], [L, 0, 1.3]); } }
  material("slate") { hull() { box([0.5, -15, 14.5], [L - 0.5, -0.5, 16]); box([5, -10.5, 20.5], [L - 5, -6.5, 20.6]); } hull() { box([0.5, -21.5, 14.5], [10.5, -10, 14.7]); box([5.2, -17, 17.8], [5.5, -9, 17.9]); } hull() { box([L - 10.5, -18.5, 14.5], [L - 0.5, -10, 14.7]); box([L - 5.5, -14.5, 17.8], [L - 5.2, -9, 17.9]); } }
  for (x = [8, 17.6, 27.2, 36.8, 46.4, 56, 66]) translate([x, -8.5, 18]) rotate(90) chimney_stack([6, 1.1], 4.4, BRICK, pots = 7);
}
