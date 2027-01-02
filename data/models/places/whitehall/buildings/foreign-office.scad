use <openheritage-1.scad>

// x runs east and y north on the map's own grid. Zero is the middle of the building, at the level of Whitehall. The ground is
// lower beside the park. The outline is from OpenStreetMap, and the heights of the parapets and the towers from the laser
// survey of 2020. The rows of windows are read from photographs.
STONE = "portland-stone";
$court = false; // whether a wall is in a court, where the windows are plainer
$fn = 5; // sides of half an arch: there are about 900 windows
TOP = 27.4; // parapet
CORNICE = 26.1;
BASE = -4.5;
OUTLINE = [
  [56.3, 42.1], [56.3, 43.9], [54.7, 46.5], [51.2, 46.6], [50.1, 45.4], [50.2, 47.9], [43, 48.4], [42.8, 45.6], [22.4, 46.9], [22.6, 49.4],
  [6.3, 50.5], [6.2, 48.2], [-13.9, 49.4], [-13.8, 51.1], [-21.9, 51.5], [-22, 50.1], [-54, 52.1], [-53.6, 58.4], [-70.7, 59.6], [-71.8, 42.7],
  [-69.5, 42.6], [-72.2, 7.1], [-77.7, 7.4], [-77.4, 12.3], [-90.4, 13], [-90.5, 11.8], [-92.1, 11.9], [-96.7, 10.1], [-98.8, 7.2], [-99.7, 3.7],
  [-101.4, 3.8], [-102.2, -7.5], [-104, -7.4], [-105.6, -30.4], [-103.9, -30.5], [-104.5, -41.5], [-93.8, -42.1], [-93.9, -43], [-76.6, -44.2],
  [-76.5, -42.9], [-45.7, -44.9], [-45.8, -46.1], [-32.6, -46.9], [-32.5, -45.8], [-0.8, -47.9], [-0.8, -49], [16.4, -50.3], [16.5, -49.1],
  [48.5, -51.3], [48.5, -52.5], [61.8, -53.3], [61.9, -52], [91, -54], [91.1, -55], [101.8, -54.7], [101.1, -42.8], [100.2, -42.9], [99, -15.1],
  [100.4, -15], [99.4, 4.6], [97.7, 4.5], [96.6, 32.3], [97.5, 32.4], [96.9, 43.8], [85.5, 43.4], [85.5, 42.5]
];
COURTS = [
[
  [49.7, 22.9], [48.6, 6.1], [47, 6.2], [45.5, -12.8], [47.2, -12.9], [46.2, -28.9], [18.3, -27.2], [18.4, -25], [2.2, -24], [2, -26.2], [-27, -24.3],
  [-23.9, 27.8]
],
[
  [79.7, 21.8], [78.6, 3.9], [61.6, 5.2], [62.7, 22.7]
],
[
  [84.9, -14.7], [85.9, -33.2], [59.3, -31.2], [60.7, -13.1]
],
[
  [-37.8, 28.6], [-39.1, 8.5], [-58, 9.7], [-56.6, 29.8]
]
];
// A row of windows: [sill, width, height]
PLAIN = [[0.7, 1.15, 1.9], [4.4, 1.4, 3.1], [10.3, 1.5, 4], [16.9, 1.25, 2.6], [21.6, 1.15, 1.6]];
GRAND = [[1.5, 1.7, 3.9], [8.8, 1.8, 4.6], [17, 1.8, 4.8]];

module bay(row, k) translate([0, 0, row[0]]) opening(row[2] > 2.7 && !$court ? "round" : "flat", row[1], row[2], depth = 0.45, fill = "window-glass", sides = STONE);
// What stands out round a window: its arch or its hood, its sill, and the bars of the sash
module dress(row, grand) translate([0, 0, row[0]]) {
  material(STONE) {
    if (row[2] > 3.9) translate([0, 0.01, 0]) rotate([90, 0, 0]) linear_extrude(0.13) difference() { arch(row[2] > 2.7 ? "round" : "flat", row[1] + 0.6, row[2] + 0.3); translate([0, -0.1]) arch(row[2] > 2.7 ? "round" : "flat", row[1], row[2] + 0.1); }
    if (row[0] > 1) box([-row[1] / 2 - 0.4, -0.25, -0.25], [row[1] / 2 + 0.4, 0.05, 0]);
    if (row[2] > 3.9 || row[0] == 4.4) box([-row[1] / 2 - 0.5, -0.4, row[2] + 0.35], [row[1] / 2 + 0.5, 0.05, row[2] + 0.55]);
  }
  if (row[2] > 3.5) material("dark-timber") { box([-0.035, 0.34, 0], [0.035, 0.44, row[2] - 0.1]); box([-row[1] / 2, 0.34, row[2] * 0.55], [row[1] / 2, 0.44, row[2] * 0.55 + 0.07]); }
}

function long(a, b) = norm(b - a);
function grand(a, b) = a[0] > 90 && b[0] > 90 && abs(a[1] - b[1]) > 8; // the front to Whitehall
// How many windows fit a wall
function bays(a, b) = floor(long(a, b) / ($court ? 6 : 4.3));

module along(ring) for (i = [0 : len(ring) - 1]) {
  a = ring[i]; b = ring[(i + 1) % len(ring)];
  if (long(a, b) > 4.3) let ($grand = grand(a, b), $count = bays(a, b), $gap = long(a, b) / bays(a, b)) stand(a, b) children();
}
module holes() for (k = [0 : $count - 1]) translate([($k0 + k) * $gap, 0, 0]) for (row = $grand ? GRAND : PLAIN) bay(row, k);

// The roofs beside the courts are about two metres below the parapet
module wall() {
  linear_extrude(TOP - 2 - BASE) difference() { polygon(OUTLINE); for (c = COURTS) polygon(c); }
  linear_extrude(TOP - 1.1 - BASE) difference() { polygon(OUTLINE); offset(delta = -0.9) polygon(OUTLINE); }
}

part("main") {
  openings() {
    material(STONE) translate([0, 0, BASE]) wall();
    along(OUTLINE) { $k0 = 0.5; holes(); }
    let ($court = true) for (c = COURTS) along(c) { $k0 = 0.5; holes(); }
  }
  along(OUTLINE) for (k = [0 : $count - 1]) translate([(k + 0.5) * $gap, 0, 0]) {
    for (row = $grand ? GRAND : PLAIN) dress(row, $grand);
    // columns between the upper windows on Whitehall
    if ($grand) for (row = [[8, 5.6], [16.2, 6.2]]) translate([$gap / 2, 0, row[0]]) if (k < $count - 1) pilaster(0.7, row[1], "doric", STONE, 0.3);
  }
  for (b = [[0.2, 0.35, 0.5], [7.4, 0.35, 0.5], [15.2, 0.45, 0.6], [CORNICE, 1, 1.1]]) cornice(OUTLINE, b[0], b[1], b[2], STONE, b[0] > 20 ? "brackets" : "moulded", closed = true);
  for (c = COURTS) cornice(c, CORNICE - 1.2, 0.6, 0.8, STONE, "moulded", closed = true);
  // the balustrade, with a pier every four metres or so
  for (i = [0 : len(OUTLINE) - 1]) {
    a = OUTLINE[i]; b = OUTLINE[(i + 1) % len(OUTLINE)];
    stand(a, b) {
      material("balustrade") box([0, 0.3, CORNICE], [long(a, b), 0.55, TOP - 0.15]);
      material(STONE) { box([0, 0.2, TOP - 0.17], [long(a, b), 0.65, TOP]); for (k = [0 : max(1, floor(long(a, b) / 8))]) box([k * (long(a, b) - 0.9) / max(1, floor(long(a, b) / 8)), 0.15, CORNICE], [k * (long(a, b) - 0.9) / max(1, floor(long(a, b) / 8)) + 0.9, 0.7, TOP + 0.08]); }
    }
  }
  material("lead") translate([0, 0, TOP - 2.1]) linear_extrude(0.25) difference() { offset(delta = -0.7) polygon(OUTLINE); for (c = COURTS) offset(delta = 0.5) polygon(c); }
  material("slate") translate([0, 0, TOP - 1.95]) for (k = [0 : 3]) translate([0, 0, k * 0.45]) linear_extrude(0.47) difference() { offset(delta = -1.6 - k * 0.5) polygon(OUTLINE); for (c = COURTS) offset(delta = 6 + k) polygon(c); translate([-120, -60]) square([36, 60]); }
  // what is built over in the three small courts
  material("lead") { translate([0, 0, -1]) { linear_extrude(4.9) polygon(COURTS[1]); linear_extrude(10.7) polygon(COURTS[2]); linear_extrude(4.5) polygon(COURTS[3]); } }
  for (c = CHIMNEYS) translate([c[0], c[1], TOP - 2]) rotate([0, 0, c[2] - 3.2]) chimney_stack([3.2, 1.1], 5.2, stone = STONE, cap = "moulded", pots = 2, pot_height = 0.5);
}
CHIMNEYS = [[-69, 30, 90], [-69, 12, 90], [-88, -25, 90], [-64, -38, 0], [-33, -40, 0], [-12, -42, 0], [14, -43, 0], [36, -44, 0], [-10, 36, 0], [12, 35, 0], [34, 33.5, 0], [56, 8, 90], [55, -22, 90], [80, 30, 0], [90, 10, 90], [90, -20, 90], [70, -42, 0], [-36, 40, 0]];

// A raised block on the roof, between two corners, turned with the walls
module attic(at, size, low, high, windows = true) translate([at[0], at[1], 0]) rotate([0, 0, -3.2]) {
  openings() {
    material(STONE) box([-size[0] / 2, -size[1] / 2, low], [size[0] / 2, size[1] / 2, high - 1]);
    for (q = [[0, size[0], size[1]], [90, size[1], size[0]], [180, size[0], size[1]], [270, size[1], size[0]]]) rotate([0, 0, q[0]]) for (k = [0 : floor(q[1] / 3.6) - 1])
      translate([(k + 0.5 - floor(q[1] / 3.6) / 2) * q[1] / floor(q[1] / 3.6), -q[2] / 2, high - 4.6]) opening("round", 1.2, 2.2, depth = 0.4, fill = "window-glass", sides = STONE, ring = STONE, ring_width = 0.25, proud = 0.12);
  }
  cornice([[-size[0] / 2, -size[1] / 2], [size[0] / 2, -size[1] / 2], [size[0] / 2, size[1] / 2], [-size[0] / 2, size[1] / 2]], high - 1, 0.8, 0.9, STONE, "brackets", closed = true);
  for (q = [[0, size[0], size[1]], [90, size[1], size[0]], [180, size[0], size[1]], [270, size[1], size[0]]]) rotate([0, 0, q[0]]) {
    material("balustrade") box([-q[1] / 2, -q[2] / 2 + 0.1, high - 1], [q[1] / 2, -q[2] / 2 + 0.35, high - 0.1]);
    material(STONE) { box([-q[1] / 2, -q[2] / 2, high - 0.15], [q[1] / 2, -q[2] / 2 + 0.45, high]); for (x = [-1, 1]) box([x * (q[1] / 2 - 0.4) - 0.4, -q[2] / 2 - 0.02, high - 1], [x * (q[1] / 2 - 0.4) + 0.4, -q[2] / 2 + 0.6, high + 0.1]); }
  }
  material("lead") box([-size[0] / 2 + 0.3, -size[1] / 2 + 0.3, high - 1.2], [size[0] / 2 - 0.3, size[1] / 2 - 0.3, high - 0.85]);
}
part("towers") {
  attic([-62.2, 50.6], [16.4, 16.6], 20, 32.4); // the corner by Downing Street
  attic([-84.2, 6.3], [12.9, 12.5], 20, 40.9); // the tower over the curve to the park
  attic([-65, -23], [28, 11], 24, 30.5);
}
// The statues over the middle of the front to Whitehall
part("statues") for (y = [-10, -6.5, -3, 0.5, 4]) translate([98.5 + y * -0.05, y, TOP]) material("carved-stone") {
  turned([[0.5, 0], [0.5, 0.3], [0.35, 0.5], [0.42, 1.2], [0.3, 1.7], [0.36, 2], [0.12, 2.3], [0.17, 2.45], [0.15, 2.65], [0, 2.75]], 8);
}

// The three arches over the end of King Charles Street
part("arches") translate([91.3, -63.4, 0]) rotate([0, 0, -3.2]) {
  openings() {
    material(STONE) box([-3.5, -0.5, -1], [3.5, 9.3, 11.9]);
    translate([3.5, 4.4, 0]) rotate([0, 0, 90]) { opening("round", 3.3, 7.6, depth = 20, sides = STONE); for (s = [-1, 1]) translate([s * 3.15, 0, 0]) opening("round", 1.8, 6, depth = 20, sides = STONE); }
  }
  for (a = [90, -90]) translate([a > 0 ? 3.5 : -3.5, 4.4, 0]) rotate([0, 0, a]) {
    for (x = [-2.35, -1.95, 1.95, 2.35]) translate([x * 1, -0.3, 0.2]) column(8.2, 0.24, "doric", STONE);
    for (x = [-4.4, 4.4]) translate([x, 0, 0.2]) pilaster(0.5, 8.2, "doric", STONE, 0.2);
    cornice([[-4.9, -0.45], [4.9, -0.45]], 9.6, 0.5, 1.1, STONE, "dentils");
    material(STONE) box([-4.9, -0.5, 8.4], [4.9, 0.1, 9.6]);
    material("carved-stone") for (x = [-2.1, 2.1]) for (p = [[0, 0.5], [0.45, 0.9], [-0.4, 1]]) translate([x + p[0], -0.35, 9.6 + p[1]]) scale([0.45, 0.35, 0.75]) sphere(r = 1, $fn = 8);
  }
  cornice([[-3.5, -0.5], [3.5, -0.5], [3.5, 9.3], [-3.5, 9.3]], 11.95, 0.3, 0.4, STONE, "moulded", closed = true);
}
