use <openheritage-1.scad>

// The front to Whitehall looks along +x and y runs north. Zero is the south end of that front, at the pavement. The plan is
// from OpenStreetMap, moved 1.5 m to agree with the laser surveys of 2018 and 2020, which give the roofs. The levels of the
// front are read from photographs.
STONE = "portland-stone";
LENGTH = 90.4;
FRONT = 1.7;
COLUMNS = 5.5;
CAPITAL = 13.7;
CORNICE = 16;
TERRACE = 16.7;
ATTIC = 19.5;
BAY = LENGTH / 22;
$fn = 12;

// Where the doors are, counting the bays from the south
function door(k) = k == 13 || k == 19;
function high(k) = k < 5 || k > 16;

module urn() material(STONE) turned([[0.28, 0], [0.28, 0.2], [0.12, 0.3], [0.34, 0.6], [0.36, 0.85], [0.14, 1.05], [0.17, 1.15], [0.04, 1.6]], 8);

// Anything on the front to Whitehall: x from its south end, y into the wall
module front() stand([FRONT, -0.9], [FRONT, LENGTH - 0.9]) children();

// A plain front of sash windows: rows are [sill, width, height]
function long(a, b) = norm(b - a);
module sashes(a, b, n, rows) stand(a, b) for (k = [0 : n - 1], r = rows) translate([(k + 0.5) * long(a, b) / n, 0, r[0]])
  opening("flat", r[1], r[2], depth = 0.2, fill = "sash-window", sides = STONE);

part("whitehall-front") {
  openings() {
    material(STONE) {
      box([-16.8, -0.9, -1.5], [FRONT, LENGTH - 0.9, TERRACE]);
      box([-16.8, -0.9, TERRACE - 1], [FRONT - 0.3, 5 * BAY - 0.9, ATTIC]);
      box([-12, 17 * BAY - 0.9, TERRACE - 1], [FRONT - 0.3, LENGTH - 0.9, ATTIC]);
    }
    front() for (k = [0 : 21]) translate([(k + 0.5) * BAY, 0, 0]) {
      if (door(k)) translate([0, 0, 0.6]) opening("flat", 1.7, 3.9, depth = 0.7, fill = "black-boards", sides = STONE);
      else translate([0, 0, 1.3]) opening("flat", 1.55, 2.9, depth = 0.35, fill = "sash-window", sides = STONE);
      translate([0, 0, 6.5]) opening("flat", 1.5, 2.8, depth = 0.3, fill = "sash-window", sides = STONE);
      translate([0, 0, 10.9]) opening("flat", 1.45, 2.2, depth = 0.3, fill = "sash-window", sides = STONE);
    }
    front() translate([0, 0.3, 0]) for (k = [0 : 21]) if (high(k)) translate([(k + 0.5) * BAY, 0, TERRACE + 0.7]) opening("flat", 1.35, 1.2, depth = 0.25, fill = "sash-window", sides = STONE);
    // the south end, to Downing Street, and the court
    sashes([-16.8, -0.9], [FRONT, -0.9], 4, [[1.3, 1.4, 2.8], [6.5, 1.4, 2.8], [10.9, 1.4, 2.2], [17.2, 1.2, 1.3]]);
    sashes([-16.8, 56], [-16.8, 13], 11, [[1.3, 1.2, 2.3], [6, 1.2, 2.5], [10.6, 1.2, 2.2]]);
  }
  front() {
    for (k = [0 : 21]) translate([(k + 0.5) * BAY, 0, 0]) {
      // the blocks of the ground floor, cut deep between each row
      for (r = [0 : 7]) material(STONE) for (s = [-1, 1]) box([s * 1.55 - 0.45, -0.14, 0.95 + r * 0.52], [s * 1.55 + 0.45, 0.05, 1.4 + r * 0.52]);
      // frames, hoods and small balustrades
      material(STONE) {
        for (s = [-1, 1]) { box([s * 0.9 - 0.14, -0.14, 6.5], [s * 0.9 + 0.14, 0.05, 9.35]); box([s * 0.88 - 0.13, -0.1, 10.9], [s * 0.88 + 0.13, 0.05, 13.2]); }
        box([-1.25, -0.45, 9.55], [1.25, 0.05, 9.75]); box([-1.05, -0.2, 9.3], [1.05, 0.05, 9.56]);
        box([-1, -0.12, 13.1], [1, 0.05, 13.3]); box([-1.05, -0.2, 10.7], [1.05, 0.05, 10.9]);
      }
      translate([0, -0.28, 5.6]) balustrade([[-1, 0], [1, 0]], 0.9, STONE, pier = 2, gap = 0.36);
      if (high(k)) material(STONE) translate([0, 0.3, 0]) { box([-0.85, -0.1, TERRACE + 0.5], [0.85, 0.05, TERRACE + 0.7]); box([-0.85, -0.1, TERRACE + 1.9], [0.85, 0.05, TERRACE + 2.1]); }
    }
    // a column between every two windows, with the whole of the stonework above it standing forward
    for (k = [0 : 22]) translate([min(max(k * BAY, 0.6), LENGTH - 0.6), 0, 0]) {
      material(STONE) { box([-0.75, -0.75, -1], [0.75, 0.1, COLUMNS]); box([-0.65, -0.85, CAPITAL], [0.65, 0.1, CORNICE - 0.5]); }
      translate([0, -0.3, COLUMNS]) column(CAPITAL - COLUMNS, 0.48, "corinthian", STONE, flutes = false, sides = 14);
      material(STONE) { box([-1, -1.25, CORNICE - 0.5], [1, 0.1, CORNICE - 0.25]); box([-1.15, -1.45, CORNICE - 0.25], [1.15, 0.1, CORNICE]); }
      if (!high(k) && k > 5) { material(STONE) box([-0.4, -0.6, CORNICE], [0.4, 0.2, CORNICE + 1.25]); translate([0, -0.2, CORNICE + 1.25]) urn(); }
      else {
        material(STONE) box([-0.45, 0.05, TERRACE - 0.8], [0.45, 0.4, ATTIC]);
        material(STONE) box([-0.4, 0.05, ATTIC], [0.4, 0.75, ATTIC + 1.2]);
        translate([0, 0.4, ATTIC + 1.2]) scale(k == 0 || k == 5 || k == 17 || k == 22 ? 1.7 : 1) urn();
      }
    }
    material(STONE) { box([0, -0.25, COLUMNS - 0.4], [LENGTH, 0.1, COLUMNS]); box([0, -0.2, CAPITAL + 0.1], [LENGTH, 0.1, CAPITAL + 0.5]); }
    cornice([[0, 0], [LENGTH, 0]], CORNICE, 0.75, 0.6, STONE, "brackets");
    translate([0, 0.1, CORNICE]) balustrade([[5 * BAY, 0], [17 * BAY, 0]], 1.15, STONE, pier = BAY, gap = 0.34);
    for (e = [0, 17]) {
      cornice([[e * BAY, 0.3], [(e + 5) * BAY, 0.3]], ATTIC, 0.5, 0.4, STONE);
      translate([0, 0.5, ATTIC]) balustrade([[e * BAY, 0], [(e + 5) * BAY, 0]], 1.1, STONE, pier = BAY, gap = 0.34);
    }
    // the wall along the pavement, with steps through it to the doors
    for (w = [[0, 13.1], [14, 19.1], [20, 22]]) {
      material(STONE) box([w[0] * BAY, -3, -1], [w[1] * BAY, -2.5, 0.25]);
      translate([0, -2.75, 0.25]) balustrade([[w[0] * BAY, 0], [w[1] * BAY, 0]], 0.85, STONE, pier = BAY, gap = 0.36);
    }
    for (k = [13, 19], s = [0 : 3]) material(STONE) box([(k + 0.5) * BAY - 1.6, -2.9 + s * 0.35, -1], [(k + 0.5) * BAY + 1.6, 0, (s + 1) * 0.15]);
    for (k = [13, 19]) translate([(k + 0.5) * BAY, 0, 0]) material(STONE) { for (s = [-1, 1]) box([s * 1.05 - 0.2, -0.2, 0.6], [s * 1.05 + 0.2, 0.05, 4.7]); box([-1.3, -0.3, 4.5], [1.3, 0.05, 4.85]); }
  }
  // the roof behind the terrace
  material(STONE) box([-16.8, 10, TERRACE - 1], [-4.2, 75, ATTIC - 0.2]);
  material("slate") house_roof([-15, 5], [-4, 74], 19.5, 21.7);
  material("lead") { box([-16.5, -0.6, ATTIC - 0.1], [1, 20, ATTIC + 0.1]); box([-11.7, 69, ATTIC - 0.1], [1, LENGTH - 1.2, ATTIC + 0.1]); box([-4.3, 19.8, TERRACE - 0.1], [1.2, 69.5, TERRACE + 0.06]); }
}

// A ridged roof, or with a hip at each end
module house_roof(from, to, low, high, hip = 3) hull() {
  box([from[0], from[1], low - 0.2], [to[0], to[1], low]);
  let (x = (from[0] + to[0]) / 2) box([x - 0.05, from[1] + hip, high - 0.1], [x + 0.05, to[1] - hip, high]);
}

TREASURY = [[-36.3, 46.2], [-41.4, 46], [-41.1, 41.8], [-57, 39.8], [-58.4, 49.4], [-59.3, 49.2], [-61.9, 63.9], [-67.6, 63.4], [-68.9, 76.3], [-60.4, 77.6], [-50, 79.9], [-42, 80], [-41.5, 72], [-37.5, 62]];

part("old-treasury") {
  // the block to Horse Guards Parade, and the wing that joins it to the front
  openings() {
    material(STONE) translate([0, 0, -1]) linear_extrude(20) polygon(TREASURY);
    sashes([-42, 80], [-50, 79.9], 2, [[1.4, 1.4, 2.4], [6.2, 1.4, 3], [11.8, 1.4, 2.4], [16.2, 1.2, 1.3]]);
    sashes([-50, 79.9], [-60.4, 77.6], 3, [[1.4, 1.4, 2.4], [6.2, 1.4, 3], [11.8, 1.4, 2.4], [16.2, 1.2, 1.3]]);
    sashes([-60.4, 77.6], [-68.9, 76.3], 2, [[1.4, 1.4, 2.4], [6.2, 1.4, 3], [11.8, 1.4, 2.4], [16.2, 1.2, 1.3]]);
    sashes([-68.9, 76.3], [-67.6, 63.4], 3, [[1.4, 1.3, 2.4], [6.2, 1.3, 3], [11.8, 1.3, 2.4]]);
    sashes([-57, 39.8], [-41.1, 41.8], 5, [[1.4, 1.2, 2.4], [6.2, 1.2, 2.6], [11.8, 1.2, 2.2]]);
  }
  material(STONE) for (b = [[5, 0.12, 0.35], [15.4, 0.3, 0.45], [19.1, 0.2, 0.35]]) translate([0, 0, b[0] - b[2]]) linear_extrude(b[2]) offset(delta = b[1]) polygon(TREASURY);
  material("slate") hull() {
    translate([0, 0, 19]) linear_extrude(0.1) offset(delta = -0.9) polygon(TREASURY);
    translate([-54, 47, 22.5]) box([0, 0, 0], [5, 26, 0.1]);
  }
  for (c = [[-59.3, 73, 90], [-56.6, 66, 0], [-55.7, 60, 0], [-50.5, 54.5, 125], [-51.3, 44.7, 90], [-48.3, 44.7, 110], [-49, 74, 90], [-45, 71.5, 20]]) translate([c[0], c[1], 20]) rotate(c[2]) chimney([3, 1], 5, "brown-brick", 4);
  openings() {
    material("brown-brick") { box([-38, 63, -1], [-10, 72.5, 17]); box([-38, 72, -1], [-22.5, 80, 17]); box([-23, 72, -1], [-10, 78.5, 9]); box([-28, 78, -1], [-17.5, 94, 17.3]); box([-18, 86.5, -1], [-11, 94, 17.3]); }
    sashes([-28, 79.9], [-38, 79.9], 3, [[1.4, 1.2, 2.3], [5.6, 1.2, 2.6], [10.4, 1.2, 2.2], [14, 1.1, 1.4]]);
    sashes([-28, 94], [-28, 80], 4, [[1.4, 1.2, 2.3], [5.6, 1.2, 2.6], [10.4, 1.2, 2.2], [14, 1.1, 1.4]]);
  }
  material("slate") { hull() { box([-38, 63.3, 18.7], [-10, 72.5, 18.8]); box([-38, 67.3, 21.3], [-9, 67.4, 21.4]); } }
  material("brown-brick") box([-38, 63.3, 16], [-10, 72.5, 18.7]);
  material("lead") { box([-37.8, 72, 17], [-22.5, 79.8, 18.4]); box([-22.6, 72, 8.9], [-10, 78.4, 9.2]); box([-27.8, 78, 17.2], [-17.5, 93.8, 17.8]); box([-17.6, 86.5, 17.2], [-11, 93.8, 18.6]); }
  // the low link in the court, and the wing along Downing Street
  material("brown-brick") box([-38, 55.5, -1], [-16, 59.3, 8.4]);
  material("lead") box([-38, 55.3, 8.3], [-16, 59.4, 8.6]);
  openings() {
    material(STONE) box([-41.5, -0.3, -1], [-16, 12.6, 15.8]);
    sashes([-41.5, -0.3], [-16.8, -0.3], 6, [[1.3, 1.3, 2.6], [6, 1.3, 2.8], [11, 1.3, 2.2]]);
    sashes([-16.8, 12.6], [-41.5, 12.6], 6, [[1.3, 1.2, 2.4], [6, 1.2, 2.5], [11, 1.2, 2.1]]);
  }
  material(STONE) translate([0, 0, 15]) linear_extrude(0.4) translate([-41.8, -0.7]) square([25, 13.6]);
  material("slate") hull() { box([-41.3, 0.2, 15.7], [-16.5, 12.3, 15.9]); box([-38, 5, 16.6], [-17, 7, 16.7]); }
}
