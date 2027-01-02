// Ham House. Lengths are in metres, and zero is the gravel of the south terrace in the middle of the house, 7.4 m above
// sea level. x runs along the house from west to east, and the garden front faces minus y.
// The plan, roofs, eaves and chimneys are from the points of the laser surveys of 2018, 2021 and 2023. Windows, bays, doors,
// stone dressings and the stair are measured from photographs of the south, north and west sides. The sides of the house
// behind the Cherry Garden's hedge and above the service yard are only partly seen, so their windows are a guess.

use <openheritage-1.scad>

// ---- Walls, from the eaves in the survey less the cornice
SIDE = 22;            // the long south range, each way from the middle
SOUTH = -13.75;
WEST_END = -0.55;     // how far north the south range goes at its west end
EAST_END = -4.4;      //   and at its east end, where a narrower piece goes on
EAST_STEP = [19.7, 2.35];
WING = [9.85, 16.6];  // inner and outer walls of the two old wings
WING_END = 10;        // their north wall, from which the bays stand out
BAY_OUT = 11.85;
LOGGIA = [5.95, 7.45];  // inner wall and front of the blocks in the corners
RECESS = 2.35;        // the middle of the north front
EAVES = 13.35;        // where the cornice begins
TOP = 13.95;          // its top, and the lead gutters
OVER = 0.72;

// ---- Heights of the floors: [sill, height] of each opening, from photographs at the scale of the laser's walls
GROUND = [2.35, 2.4];  FIRST = [6.85, 2.45];  SECOND = [11.45, 1.55];
N_GROUND = [3.55, 2.45];  N_FIRST = [7.25, 2.5];  N_SECOND = [11.5, 1.6];
STRINGS = [5.6, 10.15];
PLINTH = 1.15;

BRICK = "old-red-brick";    // the range of the 1670s
OLD = "old-brick";          // the house of 1610, darker
TRIM = "warm-cream-paint";
CORNICE = "pale-golden-stone";
OCHRE = "pale-golden-stone";
SLATE = "slate";
STACK = "buff-sandstone";
SHAFT = "smooth-buff-stone";

function flip(path) = [for (i = [len(path) - 1 : -1 : 0]) [-path[i][0], path[i][1]]];

// Each face of the outside, with the outside on the right of the way along it
S_WALL = [[-SIDE, SOUTH], [SIDE, SOUTH]];
W_WALL = [[-SIDE, WEST_END], [-SIDE, SOUTH]];
E_WALL = [[SIDE, SOUTH], [SIDE, EAST_END]];
W_BACK = [[-WING[1], WEST_END], [-SIDE, WEST_END]];
RECESS_WALL = [[LOGGIA[0], RECESS], [-LOGGIA[0], RECESS]];
BAY = [[-15.85, WING_END], [-14.65, BAY_OUT], [-11.75, BAY_OUT], [-10.55, WING_END]];  // of the west wing

module south_plan() polygon([[-SIDE, SOUTH], [SIDE, SOUTH], [SIDE, EAST_END], [EAST_STEP[0], EAST_END], EAST_STEP, [WING[1] - 1, EAST_STEP[1]],
  [WING[1] - 1, -2], [-WING[1] + 1, -2], [-WING[1] + 1, WEST_END], [-SIDE, WEST_END]]);
module wing_plan() polygon([[-WING[1], -2.5], [-WING[0], -2.5], [-WING[0], WING_END], BAY[3], BAY[2], BAY[1], BAY[0], [-WING[1], WING_END]]);
module old_plan() {
  for (s = [0, 1]) mirror([s, 0]) { wing_plan(); translate([-WING[0] - 0.1, -2]) square([WING[0] - LOGGIA[0] + 0.1, LOGGIA[1] + 2]); }
  translate([-WING[0], -2.5]) square([2 * WING[0], RECESS + 2.5]);
}

// ---- Windows

module sash(height, width = 1.25, panes = [3, 2]) sash_window(width, height, panes = panes, ring = TRIM, ring_width = 0.2, proud = 0.06, sides = TRIM);
module plain_sash(height, width, panes) sash_window(width, height, panes = panes, sides = TRIM, sill = TRIM);
module leaded(height, width = 1.15) mullioned_window(width, height, lights = 2, transoms = height > 2 ? [height * 0.52] : [], stone = OCHRE, glass = "leaded-panes", bar = 0.1, depth = 0.14, ring = OCHRE, ring_width = 0.14, proud = 0.04, sides = OCHRE);
module oval_light() round_window(0.85, 0.62, bars = "none", ring = TRIM, ring_width = 0.16, proud = 0.05);
module cellar(width = 0.7, height = 0.5) opening("flat", width, height, depth = 0.15, fill = "shadow", ring = TRIM, ring_width = 0.12, sides = TRIM);

// The same opening at several places along a wall
module along(wall, at, z) stand(wall[0], wall[1]) for (x = at) translate([x, 0, z]) children();

S_WINDOWS = [-19.3, -8.67, -5.85, -2.95, 2.95, 5.85, 8.67, 19.3];
W_WINDOWS = [2.0, 5.2, 8.4, 11.6];     // from the north end of the west side
E_WINDOWS = [2.2, 6.9];
N_WINDOWS = [-4.9, -2.45, 0, 2.45, 4.9];

// A niche with a lead bust in a pale oval frame
module bust(lead = true) {
  material(TRIM) slab(0.02, 0.07) difference() { scale([0.46, 0.64]) circle(r = 1, $fn = 20); scale([0.33, 0.5]) circle(r = 1, $fn = 20); }
  material("cream-render") slab(0.01, 0.012) scale([0.36, 0.53]) circle(r = 1, $fn = 20);
  material(lead ? "weathered-lead" : "marble") translate([0, -0.1, -0.42]) {
    scale([1, 0.62, 1]) cylinder(r1 = 0.1, r2 = 0.24, h = 0.3, $fn = 10);
    translate([0, 0, -0.26]) scale([1, 0.7, 1]) cylinder(r1 = 0.05, r2 = 0.12, h = 0.28, $fn = 8);
    translate([0, 0, 0.3]) scale([1, 0.62, 1]) cylinder(r1 = 0.24, r2 = 0.07, h = 0.14, $fn = 10);
    translate([0, -0.02, 0.58]) scale([0.13, 0.14, 0.18]) sphere(r = 1, $fn = 10);
  }
}

// ---- Stone dressings

module string_course(path, z, out = 0.09) cornice(path, z, out = out, high = 0.22, stone = TRIM, kind = "plain");
module quoins(height, base = PLINTH) corner_stones(height, stone = TRIM, long = 0.55, short = 0.36, course = 0.36, proud = 0.04, base = base);
module strip(height) material(TRIM) for (i = [0 : floor((height - PLINTH) / 0.36) - 1]) translate([0, 0, PLINTH + i * 0.36])
  box([i % 2 ? -0.24 : -0.34, -0.05, 0], [i % 2 ? 0.24 : 0.34, 0, 0.345]);
module downpipe(x) translate([x, 0, 0]) material("weathered-lead") { box([-0.07, -0.16, 0.1], [0.07, -0.02, 12.9]); box([-0.16, -0.24, 12.6], [0.16, -0.02, 13.0]); }

// ---- The garden front of the 1670s

// The two bays, each of two floors, under a balcony with a window of three lights
module garden_bay() {
  bay(4, 1.15, 10.1, BRICK, roof = "lead", kind = "canted", rise = 0.02);
  // the faces of the bay, as bay() sets them out, are windows from side to side between pale posts
  path = [[-2, 0], [-1.25, -1.15], [1.25, -1.15], [2, 0]];
  for (f = [0 : 2]) stand(path[f], path[f + 1]) {
    w = norm(path[f + 1] - path[f]);
    for (fl = [[2.25, 2.5], [6.75, 2.6]]) translate([0, 0, fl[0]]) {
      material(TRIM) { box([0.02, -0.08, -0.12], [w - 0.02, 0, 0]); box([0.02, -0.08, fl[1]], [w - 0.02, 0, fl[1] + 0.16]); for (x = [0.02, w - 0.2]) box([x, -0.06, 0], [x + 0.18, 0, fl[1]]); }
      if (f == 1) { for (x = [0.25, 0.75]) translate([w * x + (x < 0.5 ? 0.06 : -0.06), 0, 0]) sash_window(w / 2 - 0.26, fl[1], panes = [3, 2]); material(TRIM) box([w / 2 - 0.09, -0.06, 0], [w / 2 + 0.09, 0, fl[1]]); }
      else translate([w / 2, 0, 0]) sash_window(w - 0.4, fl[1], panes = [3, 2]);
    }
  }
  translate([0, 0, 0]) for (z = [STRINGS[0], STRINGS[1]]) string_course(path, z);
  balustrade([[-1.9, -0.1, 10.15], [-1.2, -1.05, 10.15], [1.2, -1.05, 10.15], [1.9, -0.1, 10.15]], height = 0.85, stone = TRIM, gap = 0.3, pier = 5);
  // the window over it
  translate([0, 0, 10.15]) {
    material(TRIM) for (x = [-1.85, -0.72, 0.72, 1.85]) translate([x, -0.12, 0]) cylinder(r = 0.11, h = 2.05, $fn = 10);
    material(TRIM) for (s = [-1, 1]) box([s > 0 ? 0.6 : -2, -0.3, 2.05], [s > 0 ? 2 : -0.6, 0, 2.3]);
    for (s = [-1, 1]) translate([s * 1.28, 0, 0.7]) sash_window(0.75, 1.3, panes = [2, 2]);
    translate([0, -0.34, 0.1]) casement_window(1.05, 2.55, lights = 2, panes = [1, 4], kind = "round", ring = TRIM, ring_width = 0.14);
    material(BRICK) box([-0.5, -0.33, 0], [0.5, 0, 2]);
    translate([0, 0, 2.3]) pediment(4, 0.85, stone = TRIM, out = 0.35);
  }
}

// The stair in front of the garden door: two flights that meet over an arch
module garden_stair() {
  low = SOUTH - 2.1;  high = SOUTH;  LAND = 1.65;  FOOT = 5;
  material(BRICK) difference() {
    translate([0, high + 0.05, 0]) rotate([90, 0, 0]) linear_extrude(2.1) polygon([[-FOOT, -0.5], [FOOT, -0.5], [FOOT, 0.02], [1.15, LAND - 0.12], [-1.15, LAND - 0.12], [-FOOT, 0.02]]);
    translate([0, low - 0.1, 0]) rotate([90, 0, 180]) translate([0, 0, 0]) linear_extrude(0.9) arch("round", 0.95, 1.25);
  }
  material("shadow") translate([0, low + 0.75, 0]) box([-0.6, 0, -0.2], [0.6, 0.05, 1.4]);
  material("portland-stone") box([-1.2, low - 0.04, LAND - 0.13], [1.2, high, LAND]);
  for (s = [-1, 1]) {
    material("portland-stone") for (i = [0 : 9]) box([min(s * (1.15 + i * 0.385), s * (1.15 + (i + 1) * 0.385)), low + 0.28, -0.3], [max(s * (1.15 + i * 0.385), s * (1.15 + (i + 1) * 0.385)), high, LAND - (i + 1) * 0.16]);
    balustrade([[s * 1.15, low + 0.12, LAND], [s * FOOT, low + 0.12, 0.1]], height = 0.85, stone = TRIM, gap = 0.3, pier = 4.2);
    material(TRIM) translate([s * (FOOT + 0.15), low + 0.12, 0]) { box([-0.25, -0.25, -0.4], [0.25, 0.25, 1.05]); box([-0.32, -0.32, 1.05], [0.32, 0.32, 1.17]); }
  }
  balustrade([[-1.15, low + 0.12, LAND], [1.15, low + 0.12, LAND]], height = 0.85, stone = TRIM, gap = 0.28, pier = 3);
}

module garden_door() {
  sash_window(1.15, 3.1, panes = [3, 3], ring = TRIM, ring_width = 0.16, sides = TRIM);
  material(TRIM) { for (s = [-1, 1]) box([s * 0.95 - 0.15, -0.14, 0], [s * 0.95 + 0.15, 0, 3.3]); box([-1.2, -0.3, 3.3], [1.2, 0, 3.62]); }
  translate([0, 0, 3.62]) cornice([[-1.15, 0], [1.15, 0]], 0.2, out = 0.45, high = 0.24, stone = CORNICE);
}

// ---- The roofs, as solid hips that run into each other. `low` is the outline at the eaves, `high` the ridge or flat top

module hip(low, high, foot = TOP - 0.02, ridge) hull() {
  translate([low[0][0], low[0][1], foot]) cube([low[1][0] - low[0][0], low[1][1] - low[0][1], 0.02]);
  translate([high[0][0], high[0][1], ridge - 0.02]) cube([max(0.06, high[1][0] - high[0][0]), max(0.06, high[1][1] - high[0][1]), 0.02]);
}
SR = 16.6;  // ridge of the south range
NR = 17.35; // ridge of the middle and the wings

module roofs() material(SLATE) {
  hip([[-22.5, -14.25], [22.6, -7.2]], [[-18.7, -10.75], [18.9, -10.65]], ridge = SR);           // along the garden front
  hip([[-22.5, -14.25], [-16.5, -0.2]], [[-19.45, -10.8], [-19.35, -3.2]], ridge = SR - 0.15);   // along the west side
  hip([[10, -14.25], [22.6, -4.1]], [[13.5, -10.8], [19.2, -7.6]], ridge = SR);                  // the south-east corner
  hip([[-16, -5.3], [20.2, 1.9]], [[-13.2, -1.75], [17, -1.65]], ridge = NR);                    // across the middle
  for (s = [-1, 1]) {
    hip([[s * 13.25 - 3.9, -7], [s * 13.25 + 3.9, 9.9]], [[s * 13.25 - 0.05, -4], [s * 13.25 + 0.05, 6.9]], ridge = NR);  // the wings
    hip([[s * 13.25 - 3.3, -14], [s * 13.25 + 3.3, -3]], [[s * 13.25 - 0.05, -10.7], [s * 13.25 + 0.05, -3.2]], ridge = SR);
    hull() {  // over the bays
      translate([0, 0, TOP - 0.02]) linear_extrude(0.02) polygon([for (p = BAY) [-s * (p[0] + (p[0] + 13.2 < 0 ? -0.3 : 0.3)), p[1] + 0.45]]);
      translate([s * 13.25 - 0.03, 6.8, NR - 0.02]) cube([0.06, 0.1, 0.02]);
    }
  }
}
// Rolls of lead along the hips of the garden front
module rolls() material("lead") for (s = [-1, 1]) { bar([s * 22.4, -14.2, TOP + 0.03], [s * 18.8, -10.72, SR + 0.03], 0.2); bar([s * 10.1, -14.2, TOP + 0.05], [s * 7.9, -10.72, SR + 0.05], 0.2); }
// The leads between the roofs, and over the corner blocks
module leads() material("lead") {
  translate([0, 0, TOP - 0.3]) linear_extrude(0.3) { offset(delta = 0.3) south_plan(); offset(delta = 0.3) old_plan(); translate([-17, -13]) square([34, 13]); }
  box([-12, -9.5, TOP - 0.1], [12, -4, 14.35]);
}

// ---- Chimneys

// Shafts side by side under one cap, as at the corners of the garden front
module cluster(x0, x1, y0, y1, top) translate([x0, y0, 0]) {
  w = x1 - x0;  d = y1 - y0;
  material(STACK) {
    box([0, 0, 13.5], [w, d, 15.9]);
    for (i = [0, 1]) translate([w * (0.25 + 0.5 * i), d / 2, 15.9]) linear_extrude(top - 16.9) offset(delta = 0.001) intersection() { square([w * 0.47, d * 0.94], center = true); rotate(45) square(max(w * 0.47, d * 0.94) * 1.12, center = true); }
    for (k = [0 : 2]) translate([0, 0, top - 1 + k * 0.28]) box([-0.06 - k * 0.07, -0.06 - k * 0.07, 0], [w + 0.06 + k * 0.07, d + 0.06 + k * 0.07, 0.3]);
  }
  material(SHAFT) box([-0.1, -0.1, top - 0.16], [w + 0.1, d + 0.1, top]);
  for (i = [0 : 2]) translate([w * (0.2 + 0.3 * i), d / 2, top]) chimney_pot(height = 0.3);
}
// The tall breast on the outside of each wing, with five round and square shafts in a row
module wing_chimney() {
  Y = [3.35, 7.45];  X = [-17.75, -16.3];  B = 15.9;
  material(OLD) box([X[0], Y[0], -0.5], [X[1], Y[1], B]);
  for (y = [0, 1]) for (i = [0 : 41]) material(TRIM) { w = i % 2 ? 0.28 : 0.46; box([X[0] - 0.04, y ? Y[1] - w : Y[0] - 0.04, PLINTH + i * 0.35], [X[0] + w, y ? Y[1] + 0.04 : Y[0] + w, PLINTH + i * 0.35 + 0.335]); }
  for (z = [STRINGS[0], STRINGS[1], 14.2, B]) material(TRIM) box([X[0] - 0.1, Y[0] - 0.1, z - 0.24], [X[1], Y[1] + 0.1, z]);
  material(SHAFT) {
    hull() { box([X[0], Y[0], B], [X[1] + 0.2, Y[1], B + 0.35]); box([X[0] + 0.2, Y[0] + 0.3, B + 0.35], [X[1], Y[1] - 0.3, B + 0.75]); }
    for (i = [0 : 4]) translate([(X[0] + X[1]) / 2, Y[0] + 0.72 + i * 0.665, B + 0.7]) {
      if (i % 2) translate([-0.27, -0.27, 0]) cube([0.54, 0.54, 2.95]); else cylinder(r = 0.29, h = 2.95, $fn = 14);
      translate([-0.33, -0.33, 0]) cube([0.66, 0.66, 0.12]);
    }
    for (k = [0 : 2]) box([X[0] + 0.3 - k * 0.04, Y[0] + 0.38 - k * 0.04, B + 3.6 + k * 0.25], [X[1] - 0.25 + k * 0.04, Y[1] - 0.38 + k * 0.04, B + 3.9 + k * 0.25]);
  }
}

// ---- The north front of 1610

// The corner blocks stand on open arches, three sides of which can be seen
module loggia_arch(width = 2.2) { opening("round", width, 4.1, depth = 1.2, sides = OCHRE, ring = OCHRE, ring_width = 0.35, proud = 0.06, fill = "shadow"); }

module front_door() {
  // two columns of grey marble on carved pedestals carry an entablature over an arched door of 1610
  material("caen-stone") box([-1.75, -0.12, 0], [1.75, 0, 4.35]);
  material("marble") { slab(0.01, 0.2) difference() { translate([-1.3, 2.3]) square([2.6, 2.0]); arch("round", 1.6, 3.15); } }
  // the two coats of arms, one with a gold crown and one quartered, and the studs and scrolls carved round them
  material("blue-paint") { box([-1.0, -0.25, 3.5], [-0.7, -0.2, 3.85]); for (q = [0, 1]) box([0.7 + q * 0.15, -0.25, 3.5 + q * 0.175], [0.85 + q * 0.15, -0.2, 3.675 + q * 0.175]); }
  material("gold-paint") { box([-0.94, -0.27, 3.6], [-0.76, -0.24, 3.68]); for (x = [-0.92, -0.85, -0.78]) box([x - 0.02, -0.27, 3.68], [x + 0.02, -0.24, 3.76]); }
  material("caen-stone") {
    for (q = [0, 1]) box([0.7 + q * 0.15, -0.25, 3.675 - q * 0.175], [0.85 + q * 0.15, -0.2, 3.85 - q * 0.175]);
    for (a = [0 : 15 : 180]) translate([0.93 * cos(a), -0.2, 2.35 + 0.93 * sin(a)]) rotate([90, 0, 0]) cylinder(r = 0.045, h = 0.05, $fn = 8);
    for (s = [-1, 1], c = [[1.12, 3.6, 0.1], [1.12, 3.9, 0.1], [0.55, 3.8, 0.1], [0.5, 4.08, 0.08], [0.85, 4.1, 0.09], [1.1, 4.12, 0.07]]) translate([s * c[0], -0.2, c[1]]) rotate([90, 0, 0]) linear_extrude(0.04) difference() { circle(r = c[2], $fn = 12); circle(r = c[2] - 0.04, $fn = 12); }
  }
  material("caen-stone") for (s = [-1, 1]) box([s * 0.95 - 0.15, -0.2, 0], [s * 0.95 + 0.15, 0, 2.3]);
  translate([0, -0.13, 0]) material("brown-bronze") slab(0.01, 0.02) arch("round", 1.62, 3.15);
  material("larch-boards") translate([0, -0.17, 0]) { for (x = [-0.4, 0.4], z = [0.55, 1.6]) for (s = [-1, 1]) { box([x + s * 0.33 - 0.025, -0.02, z - 0.45], [x + s * 0.33 + 0.025, 0.02, z + 0.45]); box([x - 0.33, -0.02, z + s * 0.45 - 0.025], [x + 0.33, 0.02, z + s * 0.45 + 0.025]); } for (x = [-0.4, 0.4], z = [0.55, 1.6]) translate([x, 0, z]) rotate([0, 45, 0]) cube([0.3, 0.05, 0.3], center = true); for (a = [0 : 15 : 180]) translate([0, 0, 2.36]) rotate([0, -a, 0]) box([0.15, -0.02, -0.02], [0.68, 0.02, 0.02]); }
  for (s = [-1, 1]) translate([s * 1.5, -0.75, 0]) {
    material("caen-stone") { box([-0.42, -0.42, 0], [0.42, 0.42, 0.25]); box([-0.34, -0.34, 0.25], [0.34, 0.34, 1.2]); box([-0.4, -0.4, 1.2], [0.4, 0.4, 1.32]); }
    material("granite") translate([0, 0, 1.32]) cylinder(r1 = 0.22, r2 = 0.19, h = 2.65, $fn = 16);
    material("caen-stone") translate([0, 0, 3.97]) { cylinder(r1 = 0.2, r2 = 0.3, h = 0.26, $fn = 16); box([-0.33, -0.33, 0.26], [0.33, 0.33, 0.36]); }
  }
  material("caen-stone") { box([-1.95, -1.15, 4.33], [1.95, 0, 4.95]); for (x = [-1.5 : 0.75 : 1.5]) box([x - 0.13, -1.2, 4.5], [x + 0.13, -1.1, 4.9]); box([-0.16, -1.1, 3.35], [0.16, 0, 4.33]); }
  cornice([[-1.95, 0], [-1.95, -1.15], [1.95, -1.15], [1.95, 0]], 5.3, out = 0.38, high = 0.36, stone = "caen-stone");
  material("weathered-lead") box([-2.3, -1.5, 5.28], [2.3, 0, 5.32]);
}

module bay_windows(path) for (f = [0 : 2]) {
  w = norm(path[f + 1] - path[f]);  wide = f == 1 ? 1.35 : 1.0;  panes = f == 1 ? [3, 2] : [2, 2];
  stand(path[f], path[f + 1]) {
    for (fl = [[2.0, 2.65], [6.95, 2.5], [11.6, 1.45]]) translate([w / 2, 0, fl[0]]) plain_sash(fl[1], wide, panes);
    translate([w / 2, 0, 0.55]) opening("flat", wide, 0.5, depth = 0.1, fill = "shadow", sides = TRIM);
  }
}

// The parts of the north front that are the same on both sides, drawn for the west
module north_side(solid) {
  inner = [[-LOGGIA[0], LOGGIA[1]], [-WING[0], LOGGIA[1]]];       // front of the corner block, walking west
  court = [[-LOGGIA[0], RECESS], [-LOGGIA[0], LOGGIA[1]]];        // its side towards the door
  back = [BAY[3], BAY[2], BAY[1], BAY[0]];
  w = WING[0] - LOGGIA[0];
  if (solid) {
    for (f = [0 : 2]) stand(back[f], back[f + 1]) translate([norm(back[f + 1] - back[f]) / 2, 0, 5.9]) bust();
    stand(inner[0], inner[1]) { translate([w / 2, 0, 6.35]) bust(); for (x = [w / 2 - 1.3, w / 2 + 1.3]) material(OCHRE) box([x - 0.24, -0.08, 0.3], [x + 0.24, 0, 3.05]); }
    translate([-LOGGIA[0], LOGGIA[1], 0]) rotate(180) quoins(12.1);
    translate([-WING[0], WING_END, 0]) rotate(180) quoins(12.1);
    translate([-WING[1], WING_END, 0]) rotate(270) quoins(12.1);
    for (z = [STRINGS[0], STRINGS[1]]) string_course([[-LOGGIA[0], RECESS], [-LOGGIA[0], LOGGIA[1]], [-WING[0], LOGGIA[1]]], z);
    string_course([[-WING[0], LOGGIA[1]], [-WING[0], WING_END], BAY[3], BAY[2], BAY[1], BAY[0], [-WING[1], WING_END], [-WING[1], WEST_END]], 1.6, out = 0.05);
  } else {
    bay_windows(back);
    stand(inner[0], inner[1]) translate([w / 2, 0, 0]) { translate([0, 0, 1.15]) loggia_arch(); translate([0, 0, N_FIRST[0]]) leaded(N_FIRST[1], 1.25); translate([0, 0, N_SECOND[0]]) leaded(N_SECOND[1], 1.25); }
    stand(court[0], court[1]) translate([2.6, 0, 0]) { translate([0, 0, 1.15]) loggia_arch(2); translate([0, 0, N_FIRST[0]]) leaded(N_FIRST[1]); translate([0, 0, N_SECOND[0]]) leaded(N_SECOND[1]); }
    stand([-WING[0], LOGGIA[1]], [-WING[0], WING_END]) translate([1.2, 0, 0]) for (fl = [N_GROUND, N_FIRST, N_SECOND]) translate([0, 0, fl[0]]) leaded(fl[1], 0.75);
    stand([-WING[1], WING_END], [-WING[1], WEST_END]) for (fl = [N_GROUND, N_FIRST, N_SECOND]) translate([9, 0, fl[0]]) leaded(fl[1]);
  }
}

// ==== The house of 1610

part("jacobean") {
  openings() {
    material(OLD) translate([0, 0, -0.6]) linear_extrude(EAVES + 0.7) old_plan();
    along(RECESS_WALL, [for (x = N_WINDOWS) x + LOGGIA[0]], N_FIRST[0]) leaded(N_FIRST[1], 1.2);
    along(RECESS_WALL, [for (x = N_WINDOWS) x + LOGGIA[0]], N_SECOND[0]) leaded(N_SECOND[1], 1.2);
    along(RECESS_WALL, [for (x = [-4.9, -2.6, 2.6, 4.9]) x + LOGGIA[0]], N_GROUND[0] - 0.3) leaded(N_GROUND[1], 1.15);
    along(RECESS_WALL, [for (x = [-4.9, -2.6, 2.6, 4.9]) x + LOGGIA[0]], 1.6) cellar(0.6, 0.45);
    for (s = [0, 1]) mirror([s, 0, 0]) north_side(false);
  }
  for (s = [0, 1]) mirror([s, 0, 0]) { north_side(true); wing_chimney(); }
  along(RECESS_WALL, [for (x = [-4.9, -2.45, 2.45, 4.9]) x + LOGGIA[0]], 6.5) bust();
  for (z = [STRINGS[0], STRINGS[1]]) string_course(RECESS_WALL, z);
  translate([0, RECESS, 1.17]) rotate(180) front_door();
  // the low block in the service yard, open on columns to the south
  material(BRICK) box([-23.2, 3.2, -0.5], [-16.4, 9, 2.9]);
  material("cream-paint") { box([-23.3, 0.3, 2.9], [-16.4, 9.1, 3.2]); for (x = [-22.9, -21, -19.3]) translate([x, 0.7, 0]) cylinder(r1 = 0.19, r2 = 0.16, h = 2.9, $fn = 12); }
  // the paved terrace in front of the door, and its steps
  material("york-stone") box([-LOGGIA[0] + 0.02, RECESS - 0.1, -0.3], [LOGGIA[0] - 0.02, 8.3, 1.17]);
  material("york-stone") for (i = [0 : 3]) box([-1.9, 8.2, -0.3], [1.9, 8.6 + (i + 1) * 0.4, 1.17 - (i + 1) * 0.12]);
  for (s = [-1, 1]) { material(BRICK) box([s * 2.15 - 0.22, 8.0, -0.3], [s * 2.15 + 0.22, 9.9, 1.35]); material(TRIM) box([s * 2.15 - 0.27, 7.95, 1.35], [s * 2.15 + 0.27, 9.95, 1.45]); }
}

// ==== The range and the roofs of the 1670s

part("lauderdale") {
  openings() {
    material(BRICK) translate([0, 0, -0.6]) linear_extrude(EAVES + 0.7) south_plan();
    along(S_WALL, [for (x = S_WINDOWS) x + SIDE], GROUND[0]) sash(GROUND[1]);
    along(S_WALL, [for (x = concat(S_WINDOWS, [0])) x + SIDE], FIRST[0]) sash(FIRST[1]);
    along(S_WALL, [for (x = concat(S_WINDOWS, [0])) x + SIDE], SECOND[0]) sash(SECOND[1]);
    along(S_WALL, [for (x = [-19.3, -8.67, -5.95, 5.95, 8.67, 19.3]) x + SIDE], 0.25) oval_light();
    along(W_WALL, [for (i = [1 : 3]) W_WINDOWS[i]], GROUND[0]) sash(GROUND[1]);
    along(W_WALL, [W_WINDOWS[0]], 3.35) sash(1.55);
    along(W_WALL, [W_WINDOWS[0]], 0.35) opening("flat", 1.05, 2.15, depth = 0.15, fill = "navy-door", ring = TRIM, ring_width = 0.18, sides = TRIM);
    along(W_WALL, [for (i = [1 : 3]) W_WINDOWS[i]], 0.05) opening("round", 1.1, 1.15, depth = 0.15, fill = "leaded-panes", ring = TRIM, ring_width = 0.24, sides = TRIM);
    along(W_WALL, W_WINDOWS, FIRST[0]) sash(FIRST[1]);
    along(W_WALL, W_WINDOWS, SECOND[0]) sash(SECOND[1]);
    for (f = [GROUND, FIRST, SECOND]) { along(E_WALL, E_WINDOWS, f[0]) sash(f[1]); along(W_BACK, [2.7], f[0]) sash(f[1], 1.1); }
    for (f = [GROUND, FIRST, SECOND]) along([[EAST_STEP[0], EAST_END], EAST_STEP], [3.4], f[0]) sash(f[1]);
  }
  along(S_WALL, [SIDE - 13.4, SIDE + 13.4], 0) garden_bay();
  along(S_WALL, [for (s = [-1, 1], x = [-0.85, 0.85]) s * 13.4 + x + SIDE], 0.3) translate([0, -1.15, 0]) { material(TRIM) box([-0.5, -0.05, -0.12], [0.5, 0, 0.62]); material("shadow") box([-0.36, -0.06, 0], [0.36, 0, 0.5]); }
  along(S_WALL, [SIDE], 1.65) garden_door();
  garden_stair();
  stand(S_WALL[0], S_WALL[1]) for (x = [-16.35, -10.35, 10.35, 16.35]) translate([x + SIDE, 0, 0]) strip(EAVES);
  for (c = [[-SIDE, SOUTH, 0], [SIDE, SOUTH, 90], [SIDE, EAST_END, 180], [-SIDE, WEST_END, 270], [EAST_STEP[0], EAST_STEP[1], 180]]) translate([c[0], c[1], 0]) rotate(c[2]) quoins(EAVES - PLINTH);
  for (z = [PLINTH, STRINGS[0], STRINGS[1]]) for (p = [[[-WING[1], WEST_END], [-SIDE, WEST_END], [-SIDE, SOUTH], [-15.4, SOUTH]], [[-11.4, SOUTH], [11.4, SOUTH]], [[15.4, SOUTH], [SIDE, SOUTH], [SIDE, EAST_END], [EAST_STEP[0], EAST_END], EAST_STEP, [WING[1], EAST_STEP[1]]]])
    string_course(p, z);
  stand(W_WALL[0], W_WALL[1]) for (x = [3.6, 6.8, 10]) downpipe(x);
  stand(S_WALL[0], S_WALL[1]) for (x = [-10.95, 10.95, 15.75]) downpipe(x + SIDE);
  // the cornice, all the way round
  cornice(concat([[-SIDE, WEST_END], [-SIDE, SOUTH], [SIDE, SOUTH], [SIDE, EAST_END], [EAST_STEP[0], EAST_END], EAST_STEP, [WING[1], EAST_STEP[1]], [WING[1], WING_END]],
    flip([[-LOGGIA[0], RECESS], [-LOGGIA[0], LOGGIA[1]], [-WING[0], LOGGIA[1]], [-WING[0], WING_END], BAY[3], BAY[2], BAY[1], BAY[0]]),
    [[-LOGGIA[0], RECESS], [-LOGGIA[0], LOGGIA[1]], [-WING[0], LOGGIA[1]], [-WING[0], WING_END], BAY[3], BAY[2], BAY[1], BAY[0], [-WING[1], WING_END], [-WING[1], WEST_END]]),
    TOP, out = OVER, high = TOP - EAVES, stone = CORNICE, kind = "brackets", closed = true);
  roofs();
  leads();
  rolls();
  material("lead") box([-23.35, 0.25, 3.2], [-16.4, 9.15, 3.26]);
  material("portland-stone") for (i = [0, 1]) box([-22.9 - (1 - i) * 0.3, -3.5 - (1 - i) * 0.3, -0.3], [-SIDE, -1.6 + (1 - i) * 0.3, 0.17 + i * 0.16]);
  cluster(-18, -15.6, -10.6, -8.3, 20.2);
  cluster(16.15, 18.95, -9.9, -7.5, 20.4);
  cluster(-18.5, -17.1, -5.2, -3.9, 19.5);
  for (x = [-4.5, 0.5, 4.85]) translate([x, -6.3, 13.9]) chimney_stack([1.6, 1.6], 6.2, stone = STACK, cap = "stepped", trim = SHAFT, pots = 0);
  for (x = [[-9.75, 3.8], [10.1, 6.2]]) translate([x[0], x[1], 13.8]) chimney_stack([0.75, 0.75], 3.2, stone = STACK, cap = "stepped", trim = SHAFT, pots = 0);
  material("grey-paint") box([-8, -7, 14], [-6.1, -5.4, 18.2]);      // the top of the lift and plant
  material("white-paint") translate([0.4, -1.7, 17.2]) cylinder(r = 0.05, h = 5.2, $fn = 8);  // flagstaff
}
