// Kilmodan Church. Lengths are in metres. Zero is the south-west corner, on the ground. x runs along the front to the east, and y
// runs back to the north. No laser survey covers it. "Cameras" means measured in four photographs (commons-107220696,
// commons-137370515, commons-141790687 and commons-124821474) whose cameras were fitted together, with the length of the front
// on OpenStreetMap as the ruler. They agree to about 10 cm.

use <openheritage-1.scad>

LONG = 16.2;            // OpenStreetMap
DEEP = 8.8;             // cameras 8.5, OpenStreetMap 9.1
EAVES = 4.15;           // cameras
RIDGE = 7.7;            // cameras
HIP = 4.35;             // cameras
BAY = [6.23, 10.03];    // the middle of the front, from x to x: cameras
OUT = 0.35;             // how far it stands out: cameras
APEX = 6.2;             // cameras
MID = (BAY[0] + BAY[1]) / 2;
AISLE = [4.9, 11.3];    // the back wing, from x to x, and
AISLE_END = 11.9;       // where it ends: OpenStreetMap
WALL = "white-render";
ROOF = "dark-slate";
TRIM = "dark-red-sandstone";
LEAD = "weathered-lead";

FRONT = [[0, 0], [LONG, 0]];
BAY_FRONT = [[BAY[0], -OUT], [BAY[1], -OUT]];

module small_window(panes = [4, 2]) sash_window(0.8, 1.02, panes = panes, depth = 0.14, ring = TRIM, ring_width = 0.22, proud = 0.03, sides = TRIM);
module tall_window() {
  sash_window(1.08, 2.72, panes = [5, 3], below = [5, 4], fan = 6, kind = "round", rise = 0.54, depth = 0.14, ring = TRIM, ring_width = 0.25, proud = 0.03, sides = TRIM);
}
module blind_round(r) opening("circle", 2 * r, 2 * r, depth = 0.05, fill = WALL, sides = TRIM, ring = TRIM, ring_width = 0.16, proud = 0.03);
module side_door() opening("flat", 1.05, 1.9, depth = 0.18, fill = "maroon-paint", sides = TRIM, ring = TRIM, ring_width = 0.1, proud = 0.01);

openings() {
  union() {
    house([0, 0], [LONG, DEEP], EAVES, RIDGE, WALL, ROOF, hip = HIP, overhang = 0.18);
    // The back wing, with a hipped end
    house([AISLE[0], DEEP / 2], [AISLE[1], AISLE_END], EAVES, 6.8, WALL, ROOF, along = "y", hip = 3, overhang = 0.18);
    // The middle of the front and its gable
    house([BAY[0], -OUT], [BAY[1], DEEP / 2], EAVES, APEX, WALL, ROOF, along = "y", overhang = 0.02);
  }
  stand(FRONT[0], FRONT[1]) {
    for (x = [2.72, 13.69]) { translate([x, 0, 2.72]) small_window(); translate([x, 0, 0.91]) small_window(); }
    for (x = [5.05, 11.16]) translate([x, 0, 0.9]) tall_window();
  }
  stand(BAY_FRONT[0], BAY_FRONT[1]) translate([(BAY[1] - BAY[0]) / 2, 0, 0]) {
    for (x = [-1.35, 1.35]) translate([x, 0, 3.15]) round_window(0.46, bars = "cross", depth = 0.1, ring = TRIM, ring_width = 0.16, proud = 0.03, sides = TRIM);
    translate([0, 0, 4.77]) blind_round(0.24);
    // The old doorway, filled in and painted over
    opening("flat", 0.94, 1.78, depth = 0.1, fill = WALL, sides = TRIM, ring = TRIM, ring_width = 0.2, proud = 0.03);
  }
  // The doors in the two ends
  stand([0, DEEP], [0, 0]) translate([DEEP - 4.35, 0, 0]) side_door();
  stand([LONG, 0], [LONG, DEEP]) translate([4.6, 0, 0]) side_door();
}

// The sills of the windows, and the keystones of the tall ones
material(TRIM) stand(FRONT[0], FRONT[1]) {
  for (x = [2.72, 13.69], z = [2.72, 0.91]) translate([x, 0, z]) box([-0.63, -0.05, -0.2], [0.63, 0.05, 0]);
  for (x = [5.05, 11.16]) translate([x, 0, 0.9]) {
    box([-0.79, -0.05, -0.2], [0.79, 0.05, 0]);
    box([-0.12, -0.05, 2.74], [0.12, 0.05, 3.05]);
    for (s = [-1, 1]) translate([s * 0.67, 0, 0]) box([-0.16, -0.05, 2.1], [0.16, 0.05, 2.22]);
  }
}
// Strips of sandstone up the corners, and the band under the gable
material(TRIM) {
  for (x = BAY) { s = x == MID ? 0 : x < MID ? 1 : -1; translate([x, -OUT, 0]) box([s > 0 ? -0.02 : -0.2, -0.025, -0.5], [s > 0 ? 0.2 : 0.02, OUT + 0.02, EAVES]); }
  box([BAY[0] - 0.02, -OUT - 0.04, EAVES - 0.1], [BAY[1] + 0.02, -OUT + 0.05, EAVES + 0.04]);
  for (x = [0, LONG], y = [0, DEEP]) translate([x, y, 0]) box([x == 0 ? -0.02 : -0.22, y == 0 ? -0.02 : -0.3, -0.5], [x == 0 ? 0.22 : 0.02, y == 0 ? 0.3 : 0.02, EAVES - 0.02]);
}
// Lead along the ridge, the hips and the edges of the gable
module run(a, b, w = 0.22, m = LEAD) material(m) bar(a, b, w);
o = 0.18; dz = o * (RIDGE - EAVES) / (DEEP / 2);
run([HIP, DEEP / 2, RIDGE - 0.02], [LONG - HIP, DEEP / 2, RIDGE - 0.02]);
for (y = [-o, DEEP + o]) { run([-o, y, EAVES - dz], [HIP, DEEP / 2, RIDGE - 0.03], 0.2); run([LONG + o, y, EAVES - dz], [LONG - HIP, DEEP / 2, RIDGE - 0.03], 0.2); }
for (x = BAY) run([x, -OUT + 0.04, EAVES + 0.02], [MID, -OUT + 0.04, APEX + 0.02], 0.13);
// Gutters and the two pipes at the corners of the front
material("black-iron") {
  box([-o - 0.1, -o - 0.1, EAVES - 0.16], [BAY[0], -o, EAVES - 0.05]);
  box([BAY[1], -o - 0.1, EAVES - 0.16], [LONG + o + 0.1, -o, EAVES - 0.05]);
  for (x = [-o - 0.1, LONG + o]) box([x, -o - 0.1, EAVES - 0.16], [x + 0.1, DEEP + o, EAVES - 0.05]);
  for (x = [0.32, LONG - 0.3]) translate([x, -0.09, -0.3]) cylinder(d = 0.11, h = EAVES + 0.2, $fn = 8);
}

// The bell tower on the gable: a block, four piers, a cornice, a stepped cap and a ball
translate([MID, 0.35, 0]) {
  material("sooty-stone") {
    box([-0.54, -0.54, 5.3], [0.54, 0.54, 6.5]);
    box([-0.58, -0.58, 6.42], [0.58, 0.58, 6.53]);
    for (x = [-0.37, 0.37], y = [-0.37, 0.37]) translate([x, y, 0]) {
      box([-0.14, -0.14, 6.5], [0.14, 0.14, 7.62]);
      box([-0.18, -0.18, 7.3], [0.18, 0.18, 7.42]);
      box([-0.17, -0.17, 6.5], [0.17, 0.17, 6.62]);
    }
    box([-0.54, -0.54, 7.58], [0.54, 0.54, 7.74]);
    box([-0.63, -0.63, 7.72], [0.63, 0.63, 7.86]);
    for (i = [0 : 2]) box([-0.44 + i * 0.13, -0.44 + i * 0.13, 7.84 + i * 0.11], [0.44 - i * 0.13, 0.44 - i * 0.13, 7.97 + i * 0.11]);
    translate([0, 0, 8.15]) turned([[0.16, 0], [0.07, 0.1], [0.07, 0.25], [0.1, 0.3]], 12);
    translate([0, 0, 8.63]) sphere(r = 0.17, $fn = 16);
  }
  material("dark-bronze") translate([0, 0, 6.75]) turned([[0.2, 0], [0.16, 0.1], [0.12, 0.3], [0.05, 0.37], [0, 0.38]], 14);
  material("black-iron") { box([-0.3, -0.02, 7.15], [0.3, 0.02, 7.2]); box([-0.02, -0.02, 7.1], [0.02, 0.02, 7.6]); }
}
// The bell's chain, down the front
material("black-iron") box([MID - 0.01, -OUT - 0.05, 1.3], [MID + 0.01, -OUT - 0.03, 6.2]);

// The red stone with two shields and "SDC 1610", from the church before this one
translate([14.87, 0, 2.0]) {
  material(TRIM) { box([-0.4, -0.03, -0.21], [0.4, 0.05, 0.21]); }
  material("red-sandstone") {
    for (x = [-0.19, 0.19]) translate([x, -0.05, 0]) rotate([90, 0, 0]) difference() {
      linear_extrude(0.025, center = true) offset(0.0) polygon([[-0.14, 0.15], [-0.05, 0.13], [0, 0.15], [0.05, 0.13], [0.14, 0.15], [0.14, -0.02], [0.08, -0.12], [0, -0.16], [-0.08, -0.12], [-0.14, -0.02]]);
      translate([0, 0, 0.005]) linear_extrude(0.05) polygon([[-0.115, 0.12], [0.115, 0.12], [0.115, -0.015], [0.06, -0.1], [0, -0.13], [-0.06, -0.1], [-0.115, -0.015]]);
    }
    translate([-0.19, -0.05, 0]) { box([-0.01, -0.015, -0.14], [0.01, 0.02, 0.13]); box([-0.12, -0.015, -0.01], [0.12, 0.02, 0.01]); }
  }
}
// The bench by the front
translate([4.1, -0.55, 0]) material("silvered-timber") {
  for (y = [-0.25, -0.12, 0.01, 0.14]) box([-0.95, y, 0.4], [0.95, y + 0.1, 0.44]);
  box([-0.95, 0.24, 0.84], [0.95, 0.29, 0.92]); box([-0.95, 0.24, 0.5], [0.95, 0.29, 0.56]);
  for (i = [0 : 16]) box([-0.92 + i * 0.114, 0.25, 0.54], [-0.87 + i * 0.114, 0.28, 0.86]);
  for (x = [-0.95, -0.03, 0.88]) { box([x, -0.25, -0.2], [x + 0.07, -0.18, 0.62]); box([x, 0.23, -0.2], [x + 0.07, 0.3, 0.92]); box([x, -0.27, 0.6], [x + 0.07, 0.28, 0.65]); }
}

// The low room in the corner behind, whose roof slopes down to the north: two photographs from the east, by eye
module wedge(grow, z) polyhedron([for (p = [[AISLE[1] - 0.1, DEEP - 0.1], [14.2 + grow, DEEP - 0.1], [14.2 + grow, DEEP + 2.6 + grow], [AISLE[1] - 0.1, DEEP + 2.6 + grow]], s = [0, 1]) [p[0], p[1], s == 0 ? z : p[1] < DEEP ? 2.8 : 1.95 - grow * 0.3]],
  [[0, 2, 4, 6], [1, 7, 5, 3], [0, 1, 3, 2], [2, 3, 5, 4], [4, 5, 7, 6], [6, 7, 1, 0]]);
material(WALL) wedge(0, -0.5);
material(ROOF) difference() { translate([0, 0, 0.1]) wedge(0.12, 1.5); wedge(0.5, 0); }
openings() { material(WALL) box([14.1, DEEP + 0.5, 0], [14.21, DEEP + 1.9, 1.9]); stand([14.21, DEEP], [14.21, DEEP + 2.6]) translate([1.2, 0, 0.75]) sash_window(0.5, 1.0, panes = [2, 3], kind = "pointed", rise = 0.35, depth = 0.05, sides = WALL); }
// The window of the back wing, and the two heat pumps below it
translate([AISLE[0], DEEP + 0.75, 0]) {
  material(TRIM) box([-0.04, -0.55, 2.55], [0.02, 0.55, 4.0]);
  material("white-paint") box([-0.06, -0.38, 2.75], [0.02, 0.38, 3.85]);
  material("window-glass") for (y = [-0.34, -0.1, 0.14], z = [2.8, 3.34]) box([-0.07, y, z], [0, y + 0.2, z + 0.46]);
  for (y = [-0.3, 0.9]) { material("white-paint") box([-0.42, y, 0.35], [-0.08, y + 0.85, 1.7]); material("black-iron") for (z = [0.7, 1.35]) translate([-0.43, y + 0.38, z]) rotate([0, 90, 0]) cylinder(d = 0.52, h = 0.05, $fn = 20); }
}
