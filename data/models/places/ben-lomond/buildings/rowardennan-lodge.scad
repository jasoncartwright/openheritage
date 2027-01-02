use <openheritage-1.scad>

// Rowardennan Lodge. x runs along the front, which faces minus y, over the lawn and down the loch. The plan is from
// OpenStreetMap. Heights are read off a photograph taken square to the front, against its length there.
FRONT = [0, 15.8];        // the oldest part, along the front
GABLE = [6.1, 15.8];      // its big gable
EAVES = 5.3;
RIDGE = 9.4;
MIDDLE = [7.8, 14.2];     // the second part, behind it, from front to back
REAR = [14.9, 22.9];      // the gable at the north end of the west side
WING = [21.5, 29.1];      // the wing of the last part
WING_BACK = 26.6;
TOWER = [20.1, 13.9];

module red() material("dark-red-paint") children();
// A block whose gables are at the ends of its length, which runs along y, with boards along the edges of its roof
module range(x0, x1, y0, y1, eaves, ridge, walls, out = [0.7, 0.3]) let (mid = (x0 + x1) / 2, half = (x1 - x0) / 2, steep = (ridge - eaves) / half, over = 0.55) {
  material(walls) translate([0, y1, 0]) rotate([90, 0, 0]) linear_extrude(y1 - y0) polygon([[x0, -0.6], [x1, -0.6], [x1, eaves], [mid, ridge], [x0, eaves]]);
  for (s = [-1, 1]) {
    material("slate") translate([0, y1 + out[1], 0]) rotate([90, 0, 0]) linear_extrude(y1 - y0 + out[0] + out[1])
      polygon([[mid, ridge + 0.03], [mid, ridge + 0.17], [mid + s * (half + over), eaves - over * steep + 0.17], [mid + s * (half + over), eaves - over * steep + 0.03]]);
    red() translate([mid + s * (half + over), y0 - out[0], eaves - over * steep - 0.02]) translate([-0.05, 0, 0]) cube([0.1, y1 - y0 + out[0] + out[1], 0.14]);
  }
}
// The boards of a gable in stand(), centred on 0, pierced with trefoils, and how far they are from the wall
module boards(wide, eaves, ridge, out = 0.7, pierced = true, deep = 0.42) let (half = wide / 2, steep = (ridge - eaves) / half, over = 0.58, n = floor(half / 0.62)) {
  red() for (s = [-1, 1]) translate([0, -out, 0]) rotate([90, 0, 0]) linear_extrude(0.07)
    polygon([[0, ridge + 0.2], [s * (half + over), eaves - over * steep + 0.2], [s * (half + over), eaves - over * steep + 0.2 - deep], [0, ridge + 0.2 - deep * 1.25]]);
  if (pierced) material("shadow") for (s = [-1, 1], i = [0 : n]) let (t = 0.45 + i * (half + 0.2) / (n + 0.3))
    for (a = [90, 210, 330]) translate([s * t + 0.06 * cos(a), -out - 0.065, ridge - t * steep - deep * 0.42 + 0.06 * sin(a)]) rotate([90, 0, 0]) cylinder(r = 0.06, h = 0.012, $fn = 7);
  // the boards underneath, in their shade
  red() for (s = [-1, 1]) translate([0, 0, 0]) rotate([90, 0, 0]) linear_extrude(out) polygon([[0, ridge - 0.02], [0, ridge + 0.06], [s * (half + over - 0.03), eaves - over * steep + 0.06], [s * (half + over - 0.03), eaves - over * steep - 0.02]]);
}
// A white window of several lights with a bar across it near the top, and stone round it
module white(wide, high, lights, sides = "red-sandstone", cross = 0.7) {
  casement_window(wide, high, lights = lights, panes = [1, 1], transom = high * cross, top = [1, 1], ring = sides, ring_width = 0.2, proud = 0.05, sill = sides);
}
// The large bay under a gable: white lights all round, a deep red cove over it, and a skirt of slates
module great_bay(wide, out, sill, head, top, lights, canted = false) {
  plan = canted ? [[-wide / 2, 0.1], [-wide / 2 + out, -out], [wide / 2 - out, -out], [wide / 2, 0.1]] : [[-wide / 2, 0.1], [-wide / 2, -out], [wide / 2, -out], [wide / 2, 0.1]];
  front = canted ? wide - 2 * out : wide;
  material("rubble") translate([0, 0, -0.6]) linear_extrude(sill + 0.6) polygon(plan);
  material("smooth-buff-stone") translate([0, 0, sill - 0.16]) linear_extrude(0.16) offset(delta = 0.08) polygon(plan);
  material("window-glass") translate([0, 0, sill]) linear_extrude(head - sill) offset(delta = -0.07) polygon(plan);
  material("fresh-white-paint") {
    for (z = [sill, sill + (head - sill) * 0.72, head - 0.12]) translate([0, 0, z]) linear_extrude(0.12) polygon(plan);
    for (i = [0 : lights]) translate([-front / 2 + i * front / lights - 0.07, -out - 0.02, sill]) cube([0.14, 0.14, head - sill]);
    for (s = [-1, 1], k = [0.5, 0.97]) translate([s * (canted ? wide / 2 - out * k : wide / 2 - 0.05) - 0.07, -out * k - 0.02, sill]) cube([0.14, 0.14, head - sill]);
  }
  red() {
    hull() { translate([0, 0, head]) linear_extrude(0.02) offset(delta = 0.04) polygon(plan); translate([0, 0, top - 0.02]) linear_extrude(0.02) offset(delta = 0.42) polygon(plan); }
    for (i = [0 : lights * 2]) translate([-front / 2 + i * front / lights / 2 - 0.04, -out - 0.47, top - 0.16]) cube([0.08, 0.3, 0.1]);
  }
  material("slate") hull() { translate([0, 0, top]) linear_extrude(0.06) offset(delta = 0.5) polygon(plan); translate([-wide / 2 + 0.3, -0.1, top + 0.62]) cube([wide - 0.6, 0.2, 0.03]); }
}
// the twisted posts between the skirt and the boards of the gable
module posts(apart, from, to, out = 0.55) for (s = [-1, 1]) translate([s * apart / 2, -out, from]) red() { linear_extrude(to - from, twist = 720, slices = 24) square(0.13, center = true); translate([0, 0, 0]) cube([0.2, 0.2, 0.16], center = true); }
// a pair of small windows with round heads
module pair(z, count = 2, stone = "smooth-buff-stone") for (i = [0 : count - 1]) translate([(i - (count - 1) / 2) * 0.72, 0, z]) casement_window(0.5, 1.35, lights = 1, panes = [1, 1], kind = "round", ring = stone, ring_width = 0.14);

// a door with stone round it
module doorway(wide, high, fill) { material("red-sandstone") box([-wide / 2 - 0.2, -0.05, -0.3], [wide / 2 + 0.2, 0.02, high + 0.22]); material(fill) box([-wide / 2, -0.07, 0], [wide / 2, 0.03, high]); }

// ---- the oldest part: a range along the front with a gable at each end, and the big gable across it
OLD = "rubble";
translate([0, MIDDLE[0], 0]) rotate(-90) range(0, MIDDLE[0], FRONT[0], FRONT[1], EAVES, RIDGE - 0.1, OLD, [0.7, 0.5]);
range(GABLE[0], GABLE[1], -0.35, MIDDLE[0] / 2, 5.6, 9.9, OLD, [0.75, 0]);
stand([0, -0.35], [20, -0.35]) translate([(GABLE[0] + GABLE[1]) / 2, 0, 0]) {
  boards(GABLE[1] - GABLE[0], 5.6, 9.9, 0.75);
  great_bay(4.9, 0.75, 1.35, 4.5, 5.25, 6);
  posts(3.9, 5.6, 7.6);
  translate([0, 0, 6.05]) white(1.7, 1.75, 2, "smooth-buff-stone", 0.99);
}
stand([0, 0], [20, 0]) {
  translate([3.4, 0, 0]) great_bay(4.4, 0.7, 1.35, 4.35, 5.05, 5);
  // the dormer over it, under a round arch
  translate([4.2, 0.55, EAVES + 0.45]) {
    material("dark-red-paint") box([-0.72, 0, 0], [0.72, 2.2, 1.25]);
    translate([0, 0, 0.1]) casement_window(1, 1.25, lights = 2, panes = [1, 1], kind = "round", ring = "fresh-white-paint", ring_width = 0.09);
    for (s = [-1, 1]) { material("slate") translate([0, 2.6, 0]) rotate([90, 0, 0]) linear_extrude(3.1) polygon([[0, 2.1], [0, 2.24], [s * 1.2, 1.14], [s * 1.2, 1]]);
      red() translate([0, -0.48, 0]) rotate([90, 0, 0]) linear_extrude(0.06) polygon([[0, 2.24], [s * 1.24, 1.12], [s * 1.24, 0.82], [0, 1.85]]); }
    posts(1.3, 0, 1.15, 0.35);
  }
}
// its west gable, and the one at the east with a pair of small round windows
stand([0, MIDDLE[0]], [0, 0]) translate([MIDDLE[0] / 2, 0, 0]) {
  boards(MIDDLE[0], EAVES, RIDGE - 0.1);
  great_bay(4.6, 0.75, 1.35, 4.35, 5.05, 5);
  posts(3.3, 5.5, 7.4);
  translate([0, 0, 5.95]) white(1.4, 1.6, 2, "smooth-buff-stone", 0.99);
}
stand([FRONT[1], 0], [FRONT[1], 20]) {
  translate([MIDDLE[0] / 2, 0, 0]) { boards(MIDDLE[0], EAVES, RIDGE - 0.1, 0.5, false, 0.3); pair(5.8); }
  translate([6, 0, 1]) white(1.3, 2.2, 1, "smooth-buff-stone", 0.5);
}
for (c = [[GABLE[0], -0.35, 0], [GABLE[1], -0.35, 90], [0, 0, 0]]) translate([c[0], c[1], 0]) rotate(c[2]) corner_stones(5.2, stone = "smooth-buff-stone");

// ---- the second part, of 1860 to 1863
DARK = "dark-rubble";
translate([0, MIDDLE[1], 0]) rotate(-90) range(0, MIDDLE[1] - MIDDLE[0], 1.6, FRONT[1] + 0.25, 4.7, 8.1, DARK, [0.4, 0.4]);
stand([FRONT[1] + 0.25, 0], [FRONT[1] + 0.25, 20]) {
  translate([(MIDDLE[0] + MIDDLE[1]) / 2, 0, 0]) { boards(MIDDLE[1] - MIDDLE[0], 4.7, 8.1, 0.4, false, 0.3); pair(4.8, 1, "red-sandstone"); }
  translate([8.9, 0, 0.3]) doorway(1.2, 2.6, "shadow");
  translate([11.6, 0, 0.9]) white(1.1, 1.9, 1, "red-sandstone", 0.5);
  material("carriage-red") box([9.8, -0.06, 1.95], [11, 0.02, 2.75]);
  material("white-paint") box([10, -0.07, 2.08], [10.8, 0, 2.2]);
  material("paving") box([8.1, -1, -0.5], [9.7, 0, 0.28]);
}
stand([1.6, 20], [1.6, 0]) translate([20 - (MIDDLE[0] + MIDDLE[1]) / 2, 0, 0]) {
  boards(MIDDLE[1] - MIDDLE[0], 4.7, 8.1, 0.4, false, 0.3);
  pair(4.8, 1, "red-sandstone");
  doorway(1.05, 2.7, "dark-red-paint");
  material("white-paint") box([-0.45, -0.03, 2.15], [0.45, 0.02, 2.6]);
}

// ---- the north end of the west side
translate([0, REAR[1], 0]) rotate(-90) range(0, REAR[1] - REAR[0], 0.1, WING[0] + 1, EAVES, RIDGE - 0.2, DARK, [0.7, 0]);
stand([0.1, 30], [0.1, 0]) translate([30 - (REAR[0] + REAR[1]) / 2, 0, 0]) {
  boards(REAR[1] - REAR[0], EAVES, RIDGE - 0.2);
  great_bay(4.6, 1, 1.35, 4.35, 5.05, 4, true);
  posts(3.1, 5.5, 7.3);
  translate([0, 0, 5.95]) white(1.3, 1.6, 2, "red-sandstone", 0.99);
}
material(DARK) box([1.7, MIDDLE[1] - 0.5, -0.5], [FRONT[1], REAR[0] + 0.5, 4.6]);
material("slate") box([1.7, MIDDLE[1] - 0.6, 4.6], [FRONT[1], REAR[0] + 0.6, 4.75]);

// ---- the last part: the wing at the east, a round tower, and a small gable between it and the rest
BROWN = "brown-rubble";
range(WING[0], WING[1], 12.4, WING_BACK, 5.2, 9, BROWN, [0.7, 0.5]);
stand([0, 12.4], [40, 12.4]) translate([(WING[0] + WING[1]) / 2, 0, 0]) {
  boards(WING[1] - WING[0], 5.2, 9);
  translate([0, 0, 1.2]) white(2.3, 1.75, 3);
  translate([0, 0, 4.6]) white(2.3, 1.65, 3);
  material("dark-rubble") translate([0, 0, 3.02]) slab(0.05, 0.03) difference() { arch("segmental", 3.2, 0.75, 0.4); translate([0, -0.15]) arch("segmental", 2.5, 0.5, 0.25); }
}
for (x = WING) translate([x, 12.4, 0]) rotate(x == WING[0] ? 0 : 90) corner_stones(5.1, stone = "red-sandstone");
range(FRONT[1], 19.2, 13, REAR[0] + 3, 4.7, 6.6, BROWN, [0.4, 0]);
stand([0, 13], [40, 13]) translate([(FRONT[1] + 19.2) / 2 - 0.1, 0, 0]) {
  boards(3.4, 4.7, 6.6, 0.4, true, 0.3);
  translate([0, 0, 3.7]) white(1.05, 1.1, 2);
  translate([0.75, 0, 1.1]) white(0.9, 1.5, 1);
  translate([-0.7, 0, 0]) doorway(1, 2.3, "dark-timber");
}
translate([TOWER[0], TOWER[1], 0]) {
  material("red-sandstone") { translate([0, 0, -0.5]) rotate(22.5) cylinder(r = 1.55, h = 4.1, $fn = 8); translate([0, 0, 3.55]) cylinder(r1 = 1.5, r2 = 1.72, h = 0.5, $fn = 24); translate([0, 0, 6.95]) cylinder(r1 = 1.66, r2 = 1.85, h = 0.25, $fn = 24); for (z = [4.7, 6.3]) translate([0, 0, z]) cylinder(r = 1.7, h = 0.16, $fn = 24); }
  material(BROWN) translate([0, 0, 4]) cylinder(r = 1.66, h = 3, $fn = 24);
  material("slate") { translate([0, 0, 7.12]) cylinder(r1 = 2.1, r2 = 1.35, h = 1.5, $fn = 24); translate([0, 0, 8.6]) cylinder(r1 = 1.36, r2 = 0.1, h = 3.6, $fn = 24); }
  material("lead") translate([0, 0, 12.1]) cylinder(r1 = 0.14, r2 = 0.05, h = 0.5, $fn = 8);
  material("black-iron") { translate([0, 0, 12.5]) cylinder(r = 0.03, h = 1.1, $fn = 6); bar([-0.25, 0, 13.1], [0.25, 0, 13.1], 0.04); }
  for (a = [-50, -5, 40]) rotate(a) translate([0, -1.62, 4.92]) white(0.72, 1.3, 1, "red-sandstone", 0.6);
  rotate(-5) translate([0, -1.45, 1.7]) white(0.7, 1.3, 1, "red-sandstone", 0.6);
}
// the back of the wing, towards the trees: gabled dormers and a chimney
stand([WING[1], 12.4], [WING[1], WING_BACK]) {
  for (x = [3, 10.8]) { translate([x, 0, 1.2]) white(1.3, 1.7, 2); translate([x, 0.05, 4.5]) dormer(1.7, 1.5, 1, walls = BROWN, rise = 0.95) white(1.1, 1.2, 2); }
  translate([6.9, 0, 1.2]) white(1.3, 1.7, 2);
}
translate([(WING[0] + WING[1]) / 2, 20.5, 7.6]) chimney_stack([0.8, 1.7], 2.3, stone = "red-sandstone", cap = "slab", trim = "red-sandstone", pots = 3);
translate([10, REAR[1] - 4, 7.6]) chimney_stack([0.8, 1.5], 2.2, stone = "dark-rubble", cap = "slab", trim = "red-sandstone", pots = 2);

// ---- the low white wing at the back, of the twentieth century
house([-18, 23.3], [17.8, 32.3], 2.7, 5, walls = "white-render", roof = "slate");
stand([-18, 23.3], [40, 23.3]) for (x = [1.6 : 2.9 : 17]) translate([x, 0, 1]) casement_window(1.2, 1.15, lights = 2, panes = [1, 1]);
stand([-18, 40], [-18, 0]) for (x = [10.2, 14]) translate([x, 0, 1]) casement_window(1.2, 1.15, lights = 2, panes = [1, 1]);

// ---- the gravel in front of it, the grass bank below that, and the steps down to the lawn
material("gravel") box([13.2, -3.6, -0.9], [22.5, 12.9, 0.03]);
material("short-grass") hull() { box([-2.5, -3.6, -0.1], [22.5, 0.2, -0.05]); box([-4.5, -7, -2.6], [25, 0.2, -2.5]); }
translate([14.8, -3.5, 0]) {
  material("paving") for (i = [0 : 5]) box([-1, -0.45 * (i + 1) - 0.1, -3], [1, -0.45 * i, -0.28 * i]);
  for (s = [-1, 1]) material("weathered-stone") hull() { box([s * 1.2 - 0.18, -0.1, -2], [s * 1.2 + 0.18, 0, 0.35]); box([s * 1.2 - 0.18, -3, -3], [s * 1.2 + 0.18, -2.9, -1.35]); }
}
