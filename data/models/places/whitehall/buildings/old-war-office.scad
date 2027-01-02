use <openheritage-1.scad>

// x runs along Horse Guards Avenue and y back from it, close to the line of Whitehall. Zero is the corner of those two
// streets, at the pavement. The plan is from OpenStreetMap, and the roofs, the parapet and the domes are from the laser
// surveys of 2018 and 2020. The levels between them are read from photographs, with the parapet as the ruler.
STONE = "portland-stone";
RUST = "stone"; // the banded lower floors
// Its corners are cut off here, because the rounded towers fill them
OUTLINE = [
  [7.6, -1], [32.8, -1], [32.8, -2.6], [62.5, -2.6], [62.5, -0.8], [87, -0.8], [99, 4.4], [143.6, 81.9], [134.6, 93.7],
  [7.4, 76], [-1.6, 66.2], [-1.6, 55.5], [1.6, 55.5], [1.6, 14.2], [-0.4, 14.2], [-0.4, 8.2]
];
COURTS = [[[34, 13], [61.2, 13], [60.8, 56.2], [34, 56]], [[86.6, 27.5], [92, 25.5], [112, 69.5], [108, 73], [89, 70]], [[13, 30.5], [20, 30.5], [20, 42], [13, 42]], [[13, 49], [20, 49], [20, 61], [13, 61]]];
STRING = 5.6; // between the two lower rows of windows
BASE = 10.1; // where the columns stand
CAPITAL = 19.2;
CORNICE = 21.3;
PARAPET = 23;
ATTIC = 25.7;
$fn = 12;

function long(a, b) = norm(b - a);

module window(wide, high, hood = "none") {
  opening("flat", wide, high, depth = 0.4, fill = "sash-window", sides = STONE);
}

// Around a window of the main floor: small columns, and a pointed hood
module hooded(wide, high) material(STONE) {
  for (side = [-1, 1]) box([side * (wide / 2 + 0.25) - 0.16, -0.25, 0], [side * (wide / 2 + 0.25) + 0.16, 0.1, high + 0.1]);
  box([-wide / 2 - 0.55, -0.35, high + 0.1], [wide / 2 + 0.55, 0.1, high + 0.35]);
  translate([0, 0, high + 0.35]) pediment(wide + 1.1, 0.6, "triangular", STONE, out = 0.35);
}

// The four rows of an ordinary stretch of front, `n` windows wide. Put it in openings()
module rows_cut(from, to, n) for (k = [0 : n - 1]) translate([from + (k + 0.5) * (to - from) / n, 0, 0]) {
  translate([0, 0, 1.5]) window(1.5, 3.1);
  translate([0, 0, 6.5]) window(1.5, 2.5);
  translate([0, 0, 11.4]) window(1.7, 3.7);
  translate([0, 0, 16.6]) window(1.5, 2);
}
module rows(from, to, n, near = true) for (k = [0 : n - 1]) translate([from + (k + 0.5) * (to - from) / n, 0, 0]) {
  translate([0, 0, 11.4]) hooded(1.7, 3.7);
  material(STONE) {
    for (z = [1.5, 6.5]) translate([0, 0, z]) box([-1, -0.15, -0.2], [1, 0.1, 0]);
    box([-1.05, -0.2, 16.4], [1.05, 0.1, 16.6]);
  }
  if (near) translate([0, -0.2, BASE + 0.05]) balustrade([[-1.15, 0], [1.15, 0]], 0.95, STONE, pier = 2.3, gap = 0.38, kind = "square");
  else material("balustrade") box([-1.15, -0.25, BASE], [1.15, 0, BASE + 0.95]);
}

// A tall arch under a curved hood, as at each side of a corner
module great_arch_cut(at) translate([at, 0, 0]) {
  for (x = [-2, 0, 2]) {
    translate([x, 0, 1.5]) window(x == 0 ? 1.5 : 0.85, 3.1);
    translate([x, 0, 6.5]) window(x == 0 ? 1.5 : 0.85, 2.5);
  }
  translate([0, 0, 11.3]) opening("round", 4, 7.4, depth = 1, fill = STONE, sides = STONE, ring = STONE, ring_width = 0.6, proud = 0.12);
}
module great_arch(at) translate([at, 0, 0]) {
  for (side = [-1, 1]) translate([side * 3.1, 0, BASE]) pilaster(1.1, CAPITAL - BASE, "ionic", STONE, 0.35);
  // three lights with a round one over the middle
  for (x = [-1.35, 0, 1.35]) translate([x, 1, 11.5]) _glass(x == 0 ? 1.25 : 0.7, 3.5);
  material(STONE) {
    for (x = [-0.82, 0.82]) translate([x, 0.75, 11.3]) cylinder(r = 0.16, h = 3.9, $fn = 8);
    box([-2, 0.6, 15.2], [2, 1.1, 15.5]);
  }
  translate([0, 1, 15.7]) material("sash-window") slab(0.05, 0.03) arch("round", 1.7, 1.9);
  translate([0, -0.2, BASE + 0.05]) balustrade([[-2.1, 0], [2.1, 0]], 0.95, STONE, pier = 4.2, gap = 0.38, kind = "square");
  translate([0, 0, CORNICE - 0.1]) pediment(7.2, 2, "curved", STONE, out = 0.9, deep = 0.4);
  // the carved shield on the attic above
  translate([0, 0.9, CORNICE]) material(STONE) box([-3.2, 0, 0], [3.2, 3, 4.6]);
  translate([0, 0.8, CORNICE + 2.2]) material("portland-stone") { scale([0.9, 0.35, 1.2]) sphere(r = 1, $fn = 10); for (s = [-1, 1]) translate([s * 1.4, 0, -0.3]) scale([1, 0.3, 0.6]) sphere(r = 0.9, $fn = 8); }
}
module _glass(wide, high) material("sash-window") slab(0.05, 0.04) translate([-wide / 2, 0]) square([wide, high]);

// A rounded corner with its columns, and the domed tower on top of it
module corner_tower(at, facing) translate(at) rotate(facing) {
  difference() {
    material(STONE) { cylinder(r = 5.4, h = BASE, $fn = 40); cylinder(r = 5, h = ATTIC, $fn = 40); }
    for (a = [-52, 0, 52]) rotate(a) translate([0, -5, 0]) material(STONE) for (w = [[1.5, 3.1], [6.5, 2.5], [11.4, 3.7], [16.6, 2], [22, 2.2]])
      box([-0.8, -1, w[0]], [0.8, 0.6, w[0] + w[1]]);
  }
  for (a = [-52, 0, 52]) rotate(a) for (w = [[1.5, 3.1], [6.5, 2.5], [11.4, 3.7], [16.6, 2], [22, 2.2]])
    translate([0, w[0] < BASE ? -5 : -4.6, w[0]]) _glass(1.66, w[1]);
  for (a = [-78, -26, 26, 78]) rotate(a) translate([0, -5.15, BASE]) column(CAPITAL - BASE, 0.5, "ionic", STONE, sides = 12);
  ring_band(5.75, 5.65, 0.4); ring_band(5.85, BASE, 0.5); ring_band(5.8, CAPITAL + 0.9, 0.9); ring_band(6.3, CORNICE, 0.8); ring_band(5.5, ATTIC, 0.5);
  for (k = [0 : 11]) rotate(-78 + k * 14) material(STONE) translate([-0.35, -5.4, ATTIC - 0.1]) cube([0.7, 0.35, 1]);
  material("balustrade") translate([0, 0, ATTIC - 0.1]) cylinder(r = 5.2, h = 0.9, $fn = 40);
  // the tower: eight sides with a column at each corner, a smaller storey over them, then the dome and its lantern
  translate([0, 0, ATTIC]) {
    material(STONE) difference() {
      union() { rotate(22.5) cylinder(r = 3.75, h = 6.4, $fn = 8); rotate(22.5) cylinder(r = 3.45, h = 9, $fn = 8); }
      for (a = [0 : 45 : 315]) rotate(a) translate([0, -3.4, 0]) {
        slab(1.1, 1) translate([0, 2]) arch("round", 1.3, 3);
        slab(1.1, 1) translate([0, 6.7]) arch("round", 1.1, 1.8);
      }
    }
    material("shadow") rotate(22.5) cylinder(r = 2.75, h = 8.8, $fn = 8);
    for (a = [22.5 : 45 : 337.5]) rotate(a) {
      translate([0, -3.95, 0.9]) column(4.8, 0.3, "ionic", STONE, sides = 8);
      material(STONE) translate([0, -3.6, 6.3]) cylinder(r1 = 0.5, r2 = 0.2, h = 1.4, $fn = 6);
    }
  }
  ring_band(4.35, ATTIC + 0.9, 0.9); ring_band(4.5, ATTIC + 6.4, 0.6); ring_band(3.75, ATTIC + 9, 0.35);
  translate([0, 0, ATTIC + 8.9]) material(STONE) dome(3.45, 3.5, 24, 6);
  translate([0, 0, ATTIC + 12.3]) material(STONE) turned([[0.6, 0], [0.45, 0.3], [0.35, 1], [0.6, 1.15], [0.25, 1.5], [0.3, 1.9], [0.05, 2.5]], 8);
}
module ring_band(r, top, high) material(STONE) translate([0, 0, top - high]) cylinder(r1 = r - 0.3, r2 = r, h = high, $fn = 40);

// Horse Guards Avenue: an arch, four windows, the middle with its three doors, and the same again
module south() stand([0, -1], [96, -1]) children();
module middle() stand([32.8, -2.6], [62.5, -2.6]) children();
// Whitehall: the columns stand between two arches
module west_wing(y) stand([-1.6 + (y < 20 ? 1.2 : 0), y + 7], [-1.6 + (y < 20 ? 1.2 : 0), y - 7]) translate([7, 0, 0]) children();
module west() stand([1.6, 55.5], [1.6, 14.2]) children();
module north() stand([140.6, 94.5], [0.5, 75]) children();
module east() stand([96, -0.8], [146, 86]) children();
NORTH = long([140.6, 94.5], [0.5, 75]);
EAST = long([96, -0.8], [146, 86]);

module inset(by) offset(delta = -by) polygon(OUTLINE);

part("walls") {
  openings() {
    material(STONE) difference() {
      translate([0, 0, -1]) linear_extrude(PARAPET - 0.9) polygon(OUTLINE);
      for (c = COURTS) translate([0, 0, -2]) linear_extrude(40) polygon(c);
      translate([0, 0, PARAPET - 1]) linear_extrude(3) inset(0.5);
    }
    south() { rows_cut(14.5, 32, 4); great_arch_cut(11); rows_cut(64, 78, 3); great_arch_cut(82); }
    middle() {
      great_arch_cut(4);
      great_arch_cut(25.7);
      for (k = [-1 : 1]) translate([14.85 + k * 4.5, 0, 0]) {
        opening("round", 2.9, 5.6, depth = 1.2, fill = "shadow", sides = STONE);
        translate([0, 0, 11.2]) opening("round", 2, 6, depth = 0.7, fill = "sash-window", sides = STONE, ring = STONE, ring_width = 0.35, proud = 0.1);
      }
    }
    west_wing(64.5) great_arch_cut(7 - 5.5);
    west_wing(9.5) great_arch_cut(-0.5);
    west() rows_cut(0.3, 41, 10);
    north() { great_arch_cut(11); rows_cut(15, NORTH - 15, 26); great_arch_cut(NORTH - 9.5); }
    east() { great_arch_cut(11); rows_cut(15, EAST - 14, 16); great_arch_cut(EAST - 10); }
    for (c = COURTS, i = [0 : len(c) - 1]) let (a = c[(i + 1) % len(c)], b = c[i], n = floor(long(a, b) / 4.2))
      if (n > 1) stand(a, b) for (k = [0 : n - 1]) translate([(k + 0.5) * long(a, b) / n, 0, 0])
        for (w = [[1.5, 2.8], [6.5, 2.5], [11.4, 3], [16.6, 2.2], [21.5, 0]]) if (w[1] > 0) translate([0, 0, w[0]]) window(1.5, w[1]);
  }
  for (band = [[STRING, 0.14, 0.35], [BASE, 0.25, 0.45], [CAPITAL + 0.6, 0.2, 0.5], [0.9, 0.25, 1.9]])
    material(STONE) translate([0, 0, band[0] - band[2]]) linear_extrude(band[2]) difference() {
      offset(delta = band[1]) polygon(OUTLINE); offset(delta = -0.3) polygon(OUTLINE);
    }
  cornice(OUTLINE, CORNICE, 1.1, 0.95, STONE, closed = true);
  cornice([[7.6, -1], [32.8, -1]], CORNICE, 1.1, 0.95, STONE, "brackets");
  cornice([[32.8, -2.6], [62.5, -2.6]], CORNICE, 1.1, 0.95, STONE, "brackets");
}

part("fronts") {
  south() { rows(14.5, 32, 4); great_arch(11); rows(64, 78, 3); great_arch(82); }
  west_wing(64.5) great_arch(1.5);
  west_wing(9.5) great_arch(-0.5);
  west() {
    rows(0.3, 41, 10);
    for (k = [0 : 10]) translate([0.65 + k * 4, -0.55, BASE]) column(CAPITAL - BASE, 0.58, "ionic", STONE, sides = 14);
    material(STONE) { box([0, -1.2, CAPITAL], [41.3, 0, CAPITAL + 1.2]); box([0, -1.2, BASE - 0.45], [41.3, 0, BASE]); }
    cornice([[0, -1.2], [41.3, -1.2]], CORNICE, 1, 0.95, STONE, "brackets");
    material(STONE) box([0, -1.2, CORNICE - 1], [41.3, 0, CORNICE - 0.1]);
    // the porch over the two doors, with the royal arms
    translate([20.65, 0, 0]) {
      difference() {
        material(STONE) box([-5.6, -2.4, -0.5], [5.6, 0, 6.3]);
        for (x = [-2.2, 2.2]) material(STONE) box([x - 1.1, -3, 0], [x + 1.1, -1.2, 4.3]);
      }
      for (x = [-2.2, 2.2]) material("dark-red-paint") box([x - 1.1, -1.25, 0], [x + 1.1, -1.1, 4.3]);
      for (x = [-4.6, -3.8, -0.4, 0.4, 3.8, 4.6]) translate([x, -2.6, 0.5]) column(4.4, 0.3, "doric", STONE, sides = 10);
      material(STONE) box([-5.1, -3, 4.9], [5.1, -2, 5.5]);
      cornice([[-5.1, -3], [5.1, -3]], 5.9, 0.3, 0.4, STONE, "plain");
      translate([0, -2.4, 5.9]) pediment(4.4, 1.5, "curved", STONE, out = 0.6);
      translate([0, -2.55, 6.5]) material("portland-stone") scale([1, 0.3, 0.6]) sphere(r = 0.9, $fn = 10);
      for (s = [-1, 1]) translate([s * 3.8, -2.6, 6.3]) balustrade([[-1.5, 0], [1.5, 0]], 0.9, STONE, pier = 3);
    }
  }
  north() { rows(15, NORTH - 15, 26, near = false); great_arch(11); great_arch(NORTH - 9.5); }
  east() { rows(15, EAST - 14, 16, near = false); great_arch(11); great_arch(EAST - 10); }
  middle() {
    great_arch(4);
    great_arch(25.7);
    for (x = [8, 12.6, 17.1, 21.7]) translate([x, -0.4, BASE]) column(CAPITAL - BASE, 0.58, "ionic", STONE, sides = 14);
    material(STONE) box([7.3, -1, CAPITAL], [22.4, 0, CAPITAL + 1.2]);
    for (k = [-1 : 1]) translate([14.85 + k * 4.5, -0.1, 7.9]) material("portland-stone") scale([0.8, 0.3, 1.2]) sphere(r = 0.9, $fn = 10);
    // the attic over the doors, with three windows between short columns, and its pediment
    translate([14.85, 1, CORNICE]) {
      material(STONE) box([-7.6, 0, -0.5], [7.6, 6, 4.3]);
      for (k = [-1 : 1], s = [-1, 1]) translate([k * 4.5 + s * 0.85, 0, 0.9]) _glass(1.1, 2.4);
      for (x = [-6.9, -2.25, 2.25, 6.9]) translate([x, 0, 0.3]) pilaster(0.8, 3.6, "doric", STONE, 0.25);
      translate([0, 0, 4.3]) pediment(15.6, 3.3, "triangular", STONE, out = 0.6, deep = 5);
      translate([0, -0.1, 5.4]) material("portland-stone") { scale([0.9, 0.35, 1.1]) sphere(r = 1, $fn = 10); for (s = [-1, 1]) translate([s * 1.7, 0, -0.3]) scale([1.2, 0.25, 0.5]) sphere(r = 1, $fn = 8); }
    }
  }
}

// the top storey round the east court
TOPS = [[85, 73.5], [86, 77], [132, 84], [98, 15], [88, 19], [85.5, 26], [92.5, 24], [113.5, 70], [109, 74.5], [88, 71.5]];

part("roofs") {
  // the attic storey set back behind the parapet
  openings() {
    material(STONE) difference() {
      translate([0, 0, PARAPET - 2.5]) linear_extrude(ATTIC - PARAPET + 2.5) inset(4.2);
      for (c = COURTS) translate([0, 0, 0]) linear_extrude(40) offset(delta = 2) polygon(c);
    }
    stand([5.8, 56], [5.8, 14]) for (k = [0 : 9]) translate([2 + k * 4, 0, PARAPET - 0.1]) opening("flat", 1.5, 1.5, depth = 0.25, fill = "sash-window", sides = STONE);
  }
  material("lead") difference() {
    union() {
      translate([0, 0, PARAPET - 2]) linear_extrude(1) inset(0.4);
      translate([0, 0, ATTIC - 0.1]) linear_extrude(0.3) inset(4.6);
    }
    for (c = COURTS) translate([0, 0, 0]) linear_extrude(40) offset(delta = 0.1) polygon(c);
  }
  // the new storeys of the hotel, set well back
  for (b = [[[13, 15], [24, 30], 29.3], [[63, 9], [84, 18], 29.3], [[27, 58.5], [69, 71], 29], [[63, 15], [69.5, 72], 29], [[69.5, 18], [84.5, 72], 33.3]]) {
    material("window-glass") box([b[0][0], b[0][1], ATTIC - 1], [b[1][0], b[1][1], b[2] - 0.5]);
    material("lead") box([b[0][0] - 0.4, b[0][1] - 0.4, b[2] - 0.6], [b[1][0] + 0.4, b[1][1] + 0.4, b[2]]);
  }
  translate([0, 0, ATTIC - 1]) {
    material("window-glass") linear_extrude(29 - ATTIC + 0.6) polygon(TOPS);
    material("lead") translate([0, 0, 29 - ATTIC + 0.5]) linear_extrude(0.6) offset(delta = 0.3) polygon(TOPS);
    translate([109.5, 51, 3.5]) rotate(64) { material("window-glass") box([-11.5, -5, 0], [11.5, 5, 4.4]); material("lead") box([-11.9, -5.4, 4.4], [11.9, 5.4, 5]); }
  }
  // chimneys in pairs along the Whitehall side
  for (y = [20, 28, 36, 44, 52]) translate([9.5, y, ATTIC]) chimney_stack([2.4, 1.1], 2, STONE, cap = "slab", pots = 0);
  material(STONE) for (at = [[53, 76.3], [88.5, 81.5]]) translate([at[0], at[1], ATTIC - 2]) { cylinder(r = 3, h = 7, $fn = 8); translate([0, 0, 7]) dome(2.8, 3, 16, 5); translate([0, 0, 9.8]) cylinder(r1 = 0.5, r2 = 0.1, h = 1.6, $fn = 8); }
}

part("towers") {
  corner_tower([3.9, 3.8], -45);
  corner_tower([3, 70.6], -130);
  corner_tower([138.9, 88], 125);
  corner_tower([92.6, 4], 25);
}
