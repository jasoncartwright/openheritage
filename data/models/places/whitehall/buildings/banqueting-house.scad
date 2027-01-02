use <openheritage-1.scad>

// x runs east and y north along Whitehall. Zero is the south-west corner of the hall, at the pavement of Whitehall.
// The plan and the heights of the parapet and the roof are from the laser survey of 2020. The heights between them are
// read from photographs, with the top of the parapet as the ruler.
WEST = -0.4; EAST = 19.9; SOUTH = -0.3; NORTH = 36.3;
MID = 18; // the middle of both fronts
BAY = 4.47; // from window to window
BASE = 3.55; // top of the basement, where the lower columns stand
FLOOR = 12.85; // top of the lower cornice
CORNICE = 21.05; // top of the upper cornice
TOP = 23; // parapet
OUT = 0.3; // how far the middle three bays stand forward
STONE = "portland-stone";

// One order of a front, in stand(): half columns in the middle and flat pilasters beside them, in pairs at the ends
module order(from, to, kind) {
  high = to - from;
  for (at = [-3.5 * BAY - 1.75, -3.5 * BAY, -2.5 * BAY, 2.5 * BAY, 3.5 * BAY, 3.5 * BAY + 1.75])
    translate([at, 0, from]) pilaster(0.95, high, kind, STONE, 0.28);
  for (at = [-1.5, -0.5, 0.5, 1.5] * BAY)
    translate([at, -OUT - 0.2, from]) column(high, 0.52, kind, STONE, sides = 14);
}

// A cornice that steps forward over each column
module beam(top, deep, high) {
  material(STONE) {
    box([-18.5, -0.3, top - deep], [18.5, 0.3, top - high]);
    box([-1.5 * BAY - 0.8, -OUT - 0.3, top - deep], [1.5 * BAY + 0.8, 0.3, top - high]);
    for (at = [-1.5, -0.5, 0.5, 1.5] * BAY) box([at - 0.55, -OUT - 0.75, top - deep], [at + 0.55, 0, top - high]);
  }
  cornice([[-18.5, 0], [-1.5 * BAY - 0.8, 0]], top, 0.95, high, STONE, "dentils");
  cornice([[1.5 * BAY + 0.8, 0], [18.5, 0]], top, 0.95, high, STONE, "dentils");
  cornice([[-1.5 * BAY - 0.8, -OUT], [1.5 * BAY + 0.8, -OUT]], top, 0.95, high, STONE, "dentils");
  for (at = [-1.5, -0.5, 0.5, 1.5] * BAY) material(STONE) box([at - 0.75, -OUT - 1.2, top - 0.35], [at + 0.75, 0, top]);
}

module lower_window(n) {
  sash_window(1.75, 3.45, panes = [4, 3], depth = 0.35, sides = STONE, ring = STONE, ring_width = 0.32, proud = 0.14, sill = STONE);
}

// Its hood: curved over every other window and pointed between them
module hood(n) {
  translate([0, 0, 3.75]) material(STONE) box([-1.25, -0.3, 0], [1.25, 0.1, 0.35]);
  for (side = [-1, 1]) material(STONE) box([side * 1.15 - 0.14, -0.35, 3.3], [side * 1.15 + 0.14, 0.1, 4.05]);
  translate([0, 0, 4.05]) pediment(2.9, 0.95, n % 2 == 0 ? "curved" : "triangular", STONE, out = 0.5, deep = 0.1);
}

// The garland between two capitals, with a mask in the middle
module garland() material("carved-stone") {
  for (side = [-1, 1]) for (k = [0 : 5]) {
    u = -0.95 + k * 0.38;
    translate([side * 0.95 + u, -0.12, 0.78 - 0.5 * (1 - (u / 0.95) * (u / 0.95))]) sphere(r = 0.2, $fn = 6);
  }
  translate([0, -0.14, 0.8]) scale([0.8, 0.7, 1.2]) sphere(r = 0.26, $fn = 8);
}

module front() {
  order(BASE + 0.45, 11.35, "ionic");
  order(FLOOR + 0.35, 19.65, "corinthian");
  material(STONE) for (row = [[BASE, 0.45], [FLOOR, 0.35]]) {
    box([-18.5, -0.34, row[0]], [18.5, 0.1, row[0] + row[1]]);
    for (at = [-1.5, -0.5, 0.5, 1.5] * BAY) box([at - 0.72, -OUT - 0.85, row[0]], [at + 0.72, 0, row[0] + row[1]]);
  }
  beam(FLOOR, 1.5, 0.75);
  beam(CORNICE, 1.4, 0.8);
  for (n = [-3 : 3]) {
    forward = abs(n) < 2 ? -OUT : 0;
    translate([n * BAY, forward, 5.05]) hood(n + 5);
    translate([n * BAY, forward, 18.45]) garland();
    // a flat hood on two brackets over each upper window
    translate([n * BAY, forward, 17.3]) material(STONE) {
      box([-1.35, -0.45, 0.12], [1.35, 0.1, 0.38]);
      box([-1.2, -0.2, -0.25], [1.2, 0.1, 0.12]);
      for (side = [-1, 1]) box([side * 1.2 - 0.12, -0.35, -0.75], [side * 1.2 + 0.12, 0.1, 0.12]);
    }
    if (abs(n) < 2) { // a balcony of balusters under each of the middle windows
      translate([n * BAY, -OUT - 0.55, BASE + 0.05]) balustrade([[-1.35, 0], [1.35, 0]], 1.15, STONE, pier = 2.7);
      translate([n * BAY, 0, 0]) material(STONE) box([-1.5, -OUT - 0.75, BASE - 0.2], [1.5, 0, BASE + 0.05]);
    }
  }
  material(STONE) box([-18.5, -0.5, -1], [18.5, 0, 0.5]);
  cornice([[-18.5, 0], [18.5, 0]], BASE, 0.4, 0.3, STONE, "plain");
}

module front_openings() for (n = [-3 : 3]) {
  forward = abs(n) < 2 ? -OUT : 0;
  translate([n * BAY, forward, 5.05]) lower_window(n);
  translate([n * BAY, forward, 13.75]) sash_window(1.75, 3.2, panes = [4, 3], depth = 0.35, sides = STONE, ring = STONE, ring_width = 0.3, proud = 0.12, sill = STONE);
  translate([n * BAY, forward, 1]) sash_window(1.45, 1.25, panes = [4, 2], depth = 0.35, sides = STONE);
}

module on_west() stand([WEST, NORTH], [WEST, SOUTH]) translate([NORTH - MID, 0, 0]) children();
module on_east() stand([EAST, SOUTH], [EAST, NORTH]) translate([MID - SOUTH, 0, 0]) children();

part("hall") {
  openings() {
    material(STONE) {
      box([WEST, SOUTH, -1], [EAST, NORTH, CORNICE]);
      box([WEST - OUT, MID - 1.5 * BAY - 0.8, -1], [EAST + OUT, MID + 1.5 * BAY + 0.8, CORNICE]);
    }
    on_west() front_openings();
    on_east() front_openings();
  }
  on_west() front();
  on_east() front();
  cornice([[WEST, SOUTH], [EAST, SOUTH]], CORNICE, 0.9, 0.8, STONE, "dentils");
  cornice([[EAST, NORTH], [WEST, NORTH]], CORNICE, 0.9, 0.8, STONE, "dentils");
  // the parapet, with a solid pier over each column
  material(STONE) difference() {
    box([WEST - 0.1, SOUTH - 0.1, CORNICE - 0.5], [EAST + 0.1, NORTH + 0.1, CORNICE + 0.75]);
    box([WEST + 0.6, SOUTH + 0.6, CORNICE - 0.2], [EAST - 0.6, NORTH - 0.6, CORNICE + 2]);
  }
  for (x = [WEST + 0.2, EAST - 0.2]) {
    translate([0, 0, CORNICE + 0.75]) balustrade([for (k = [-3.5 : 1 : 3.5]) [x, MID + k * BAY]], TOP - CORNICE - 0.75, STONE, 0.33, 4.47);
    material(STONE) for (k = [-3.5 : 1 : 3.5]) box([x - 0.4, MID + k * BAY - 0.6, CORNICE], [x + 0.4, MID + k * BAY + 0.6, TOP + 0.1]);
    material(STONE) for (end = [-1, 1]) box([x - 0.35, MID + end * 18.2 - 0.3 - (end > 0 ? 2.2 : 0), CORNICE], [x + 0.35, MID + end * 18.2 + 0.3 + (end < 0 ? 2.2 : 0), TOP + 0.05]);
  }
  for (y = [SOUTH + 0.25, NORTH - 0.25]) translate([0, 0, CORNICE + 0.75])
    balustrade([[WEST + 0.3, y], [EAST - 0.3, y]], TOP - CORNICE - 0.75, STONE, 0.33, 4);
  // the lead roof: four slopes and a flat top
  material("lead") polyhedron(
    [[WEST + 0.5, SOUTH + 0.5, 21.3], [EAST - 0.5, SOUTH + 0.5, 21.3], [EAST - 0.5, NORTH - 0.5, 21.3], [WEST + 0.5, NORTH - 0.5, 21.3],
     [WEST + 1.4, SOUTH + 1.4, 22.2], [EAST - 1.4, SOUTH + 1.4, 22.2], [EAST - 1.4, NORTH - 1.4, 22.2], [WEST + 1.4, NORTH - 1.4, 22.2],
     [WEST + 7.6, SOUTH + 7.8, 25.6], [EAST - 7.6, SOUTH + 7.8, 25.6], [EAST - 7.6, NORTH - 7.8, 25.6], [WEST + 7.6, NORTH - 7.8, 25.6]],
    [[0, 1, 2, 3], [1, 0, 4, 5], [2, 1, 5, 6], [3, 2, 6, 7], [0, 3, 7, 4], [5, 4, 8, 9], [6, 5, 9, 10], [7, 6, 10, 11], [4, 7, 11, 8], [11, 10, 9, 8]]);
  // the flagpole, and the slanting poles for banners over Whitehall
  material("white-paint") {
    translate([10, 18, 25.5]) cylinder(r1 = 0.09, r2 = 0.05, h = 7, $fn = 8);
    for (k = [-1.5, -0.5, 0.5, 1.5]) bar([WEST + 0.3, MID + k * BAY, TOP - 0.4], [WEST - 4.2, MID + k * BAY, TOP + 1.6], 0.09);
  }
  // railings with crossed bars in front of the basement
  color_rail([WEST - 2.6, SOUTH + 0.5], [WEST - 2.6, NORTH + 0.2]);
}

module color_rail(from, to) {
  long = to[1] - from[1];
  count = round(long / 1.9);
  material("black-iron") for (k = [0 : count]) translate([from[0], from[1] + k * long / count, 0]) {
    box([-0.04, -0.04, -0.5], [0.04, 0.04, 1.15]);
    if (k < count) {
      bar([0, 0, 1.1], [0, long / count, 1.1], 0.05);
      bar([0, 0, 0.25], [0, long / count, 0.25], 0.04);
      bar([0, 0, 0.25], [0, long / count, 1.1], 0.03);
      bar([0, long / count, 0.25], [0, 0, 1.1], 0.03);
    }
  }
}

// The plastered block at the north end, where visitors go in
AWEST = 5.4; AEAST = 18.2; ANORTH = 42.5; ATOP = 22.3;
module plain_window(z, high, panes) translate([0, 0, z])
  sash_window(1.6, high, panes = panes, depth = 0.3, sides = STONE, ring = "weathered-stone", ring_width = 0.28, proud = 0.1, sill = STONE);
module flat_hood(z) translate([0, 0, z]) material("weathered-stone") {
  box([-1.25, -0.4, 0.3], [1.25, 0.1, 0.55]);
  box([-1.1, -0.18, 0], [1.1, 0.1, 0.3]);
}
part("entrance") {
  openings() {
    material("ochre-limewash") box([AWEST, NORTH - 0.5, -1], [AEAST, ANORTH, ATOP - 1.2]);
    for (n = [-1 : 1]) stand([AEAST, ANORTH], [AWEST, ANORTH]) translate([6.4 + n * 3.9, 0, 0]) {
      plain_window(5.05, 3.45, [3, 3]);
      plain_window(13.75, 3.2, [3, 3]);
      if (n > -1) translate([0, 0, 1.1]) sash_window(1.2, 1, panes = [3, 1], depth = 0.3, sides = STONE);
    }
    stand([AEAST, ANORTH], [AWEST, ANORTH]) translate([2.5, 0, 0]) opening("flat", 1.1, 2.3, fill = "grey-paint", sides = STONE);
    stand([AWEST, ANORTH], [AWEST, NORTH]) translate([3.1, 0, 0]) opening("flat", 1.5, 2.6, fill = "window-glass", sides = STONE, ring = "white-paint", ring_width = 0.4, depth = 0.3);
    // the round niche over the door, with the bust of Charles I
    stand([AWEST, ANORTH], [AWEST, NORTH]) translate([3.1, 0, 4.05]) opening("circle", 1, 1.25, fill = "ochre-limewash", sides = STONE, ring = "white-paint", ring_width = 0.22, depth = 0.25);
  }
  for (n = [-1 : 1]) stand([AEAST, ANORTH], [AWEST, ANORTH]) translate([6.4 + n * 3.9, 0, 0]) { flat_hood(8.8); flat_hood(17.3); }
  stand([AWEST, ANORTH], [AWEST, NORTH]) translate([3.1, -0.05, 4.2]) material("dark-bronze") {
    scale([1, 0.7, 1]) translate([0, 0, 0.62]) sphere(r = 0.17, $fn = 10);
    scale([1, 0.6, 0.8]) translate([0, 0, 0.3]) sphere(r = 0.3, $fn = 10);
  }
  for (band = [[BASE - 0.1, 0.4], [12.5, 0.55], [4.65, 0.2]]) material(STONE) box([AWEST - 0.1, NORTH - 0.2, band[0]], [AEAST + 0.1, ANORTH + 0.1, band[0] + band[1]]);
  cornice([[AEAST, NORTH], [AEAST, ANORTH], [AWEST, ANORTH], [AWEST, NORTH]], ATOP - 1.3, 0.3, 0.4, STONE, "plain");
  material(STONE) difference() {
    box([AWEST, NORTH - 0.2, ATOP - 1.4], [AEAST, ANORTH, ATOP - 0.95]);
    box([AWEST + 0.5, NORTH - 1, ATOP - 1.15], [AEAST - 0.5, ANORTH - 0.5, ATOP]);
  }
  translate([0, 0, ATOP - 0.95]) balustrade([[AEAST - 0.25, NORTH + 0.3], [AEAST - 0.25, ANORTH - 0.25], [AWEST + 0.25, ANORTH - 0.25], [AWEST + 0.25, NORTH + 0.3]], 0.95, STONE, 0.33, 3.2);
  material("lead") box([AWEST + 0.3, NORTH - 0.2, ATOP - 1.6], [AEAST - 0.3, ANORTH - 0.3, ATOP - 1.1]);
}
