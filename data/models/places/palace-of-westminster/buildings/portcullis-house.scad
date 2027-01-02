// Portcullis House. x runs east along Bridge Street and y runs north. Zero is the middle of the courtyard, 6.3 m above the sea,
// which is the height of the pavement on Bridge Street. The Embankment is 0.9 m higher, and Canon Row 0.5 m lower.
use <openheritage-1.scad>

PIER = "fine-ashlar";
METAL = "dark-bronze";
ROOFING = "grey-bronze";
GLASS = "window-glass";
NODE = "fresh-white-paint";

// Plan from OpenStreetMap, heights from the laser survey
X = 38.2;
Y = 27.45;
BEND = 3.1;       // radius of the corners
DEEP = -1.5;
ARCH = 5.4;       // the top of the arcade
FLOOR = 3.95;     // each of the four floors over it
EAVES = 21.6;
FLAT = 30.5;      // the walkway along the top of the roof
YARD = [22.8, 12];  // half the size of the courtyard
CHIMNEYS = concat([for (x = [-30.3, -14.5, 0, 14.5, 30.3], y = [-19.5, 19.4]) [x, y]], [for (x = [-30.3, 30.3], y = [-7.25, 7.2]) [x, y]]);
CHIMNEY_TOP = 38.2;
LONG_BAYS = 19;
SHORT_BAYS = 13;

module plan(out = 0) offset(r = BEND + out, $fn = 32) square([2 * (X - BEND), 2 * (Y - BEND)], center = true);

// ---- one bay of the wall, in `stand()`, centred on 0
module node(z) translate([0, -0.06, z]) {
  material(NODE) box([-0.46, -0.1, -0.32], [0.46, 0.1, 0.32]);
  material("shadow") translate([0, -0.1, 0]) rotate([90, 0, 0]) cylinder(h = 0.03, r = 0.17, $fn = 6);
}

module pier() {
  material(PIER) {
    translate([0, 0.5, 0]) rotate([90, 0, 0]) linear_extrude(0.62) polygon([[-0.66, DEEP], [0.66, DEEP], [0.62, ARCH], [0.4, EAVES + 0.3], [-0.4, EAVES + 0.3], [-0.62, ARCH]]);
    box([-0.72, -0.25, DEEP], [0.72, 0.3, 0.75]);
  }
  for (i = [0:4]) node(ARCH + 0.05 + i * FLOOR);
}

module storey(w, z, big) translate([0, 0, z]) {
  out = big ? 0.62 : 0.34;
  // the window that stands out, on its sill of dark metal
  material(GLASS) box([-w / 2, -out, 0.75], [w / 2, 0.3, 2.45]);
  material(METAL) {
    translate([0, -out, 0]) { box([-w / 2 - 0.06, -0.06, 0.25], [w / 2 + 0.06, out, 0.75]); box([-w / 2 - 0.1, -0.5, 2.45], [w / 2 + 0.1, out, 2.53]); for (x = [-w / 5, w / 5]) box([x - 0.045, -0.04, 0.7], [x + 0.045, 0.1, 2.46]); }
  }
  // the light shelf has a second pane over it
  material(GLASS) box([-w / 2, 0.02, 2.7], [w / 2, 0.3, 3.55]);
}

module bay(pitch, at) {
  w = pitch - 1.55;
  for (i = [0:3]) storey(w, ARCH + 0.3 + i * FLOOR, (at + i) % 2 == 0);
  material(NODE) translate([0, -0.06, 0]) rotate([90, 0, 0]) linear_extrude(0.04) difference() { translate([0, -1]) arch("segmental", pitch - 1.0, ARCH + 0.88, rise = 0.5); translate([0, -1]) arch("segmental", pitch - 1.25, ARCH + 0.75, rise = 0.5); translate([-pitch, -3]) square([2 * pitch, 7.1]); }
  // the arch at the foot, with its glass set back
  material(PIER) translate([0, 0.35, 0]) rotate([90, 0, 0]) linear_extrude(0.4) difference() { translate([-pitch / 2, 3.9]) square([pitch, ARCH - 3.9 + 0.3]); translate([0, -1]) arch("segmental", pitch - 1.25, ARCH + 0.75, rise = 0.5); }
  // a small window standing out of the roof, with its blind
  translate([0, 0, EAVES + 0.5]) {
    material(METAL) { box([-1, 0.02, 0], [1, 1.9, 1.55]); box([-1.1, -1, 1.5], [1.1, 0.4, 1.58]); }
    material(GLASS) box([-0.85, -0.06, 0.2], [0.85, 0.1, 1.4]);
  }
}

module side(half, count) {
  pitch = 2 * half / count;
  for (i = [0:count - 1]) translate([-half + (i + 0.5) * pitch, 0, 0]) bay(pitch, i);
  for (i = [0:count]) translate([-half + i * pitch, 0, 0]) pier();
}

module all_sides() {
  for (s = [0, 1]) rotate(s * 180) {
    translate([0, -Y, 0]) side(X - BEND, LONG_BAYS);
    translate([-X, 0, 0]) rotate(-90) side(Y - BEND, SHORT_BAYS);
  }
}

// ---- the rounded corners, bands of curved glass and dark metal
module corner() {
  material(METAL) for (i = [0:3]) let (z = ARCH + 0.3 + i * FLOOR) {
    translate([0, 0, z - 0.3]) cylinder(h = 1.05, r = BEND + 0.12, $fn = 32);
    translate([0, 0, z + 2.45]) cylinder(h = 0.1, r = BEND + 0.75, $fn = 32);
    for (a = [0:5]) rotate(a * 18) translate([BEND, 0, z]) box([-0.1, -0.05, 0.7], [0.1, 0.05, 3.6]);
  }
  material(METAL) translate([0, 0, EAVES + 1]) cylinder(h = 2.6, r = BEND - 0.5, $fn = 32);
  material(GLASS) translate([0, 0, EAVES + 1.3]) cylinder(h = 1.3, r = BEND - 0.35, $fn = 32);
  material(METAL) translate([0, 0, EAVES + 2.7]) cylinder(h = 0.1, r = BEND + 0.5, $fn = 32);
  material(PIER) translate([0, 0, 4.7]) cylinder(h = 0.95, r = BEND + 0.06, $fn = 32);
}

// ---- the walls
material(ROOFING) translate([0, 0, ARCH]) linear_extrude(EAVES - ARCH + 0.2) difference() { plan(-0.05); square(2 * YARD, center = true); }
material(GLASS) translate([0, 0, DEEP]) linear_extrude(ARCH - DEEP + 0.1) difference() { plan(-0.9); square(2 * YARD, center = true); }
material(GLASS) for (x = [-1, 1], y = [-1, 1]) translate([x * (X - BEND), y * (Y - BEND), ARCH]) cylinder(h = EAVES - ARCH, r = BEND, $fn = 32);
for (a = [0:3]) let (s = [[1, 1], [-1, 1], [-1, -1], [1, -1]][a]) translate([s[0] * (X - BEND), s[1] * (Y - BEND), 0]) rotate(a * 90) corner();
all_sides();

// ---- the roof, from the eaves up to a flat walk and down again to the courtyard
module ring(z0, out0, z1, out1) hull() { translate([0, 0, z0]) linear_extrude(0.01) plan(out0); translate([0, 0, z1]) linear_extrude(0.01) offset(r = max(BEND + out1, 0.5), $fn = 32) square([2 * (X - max(BEND + out1, 0.5) + min(out1, 0)) - 0, 2 * (Y - max(BEND + out1, 0.5) + min(out1, 0))], center = true); }
material(METAL) translate([0, 0, EAVES]) linear_extrude(0.35) difference() { plan(0.95); square(2 * YARD, center = true); }
material(ROOFING) difference() {
  ring(EAVES - 0.1, 0.7, FLAT, -5.7);
  hull() { translate([0, 0, 23.6]) cube([2 * YARD[0], 2 * YARD[1], 0.02], center = true); translate([0, 0, FLAT + 0.05]) cube([2 * YARD[0] + 10, 2 * YARD[1] + 9.6, 0.02], center = true); }
  translate([0, 0, 15]) cube([2 * YARD[0], 2 * YARD[1], 30], center = true);
}
// the ducts that gather the air from each pier and carry it up to a chimney
module ducts(half, count, across, feet) {
  pitch = 2 * half / count;
  for (i = [0:count]) let (x = -half + i * pitch, near = [for (c = feet) if (abs(c - x) == min([for (d = feet) abs(d - x)])) c][0])
    bar([x, -across - 0.6, EAVES + 0.5], [near + (x - near) * 0.3, -across + 5.3, FLAT + 0.1], 0.42);
}
material(METAL) for (s = [0, 1]) rotate(s * 180) {
  ducts(X - BEND, LONG_BAYS, Y, [-30.3, -14.5, 0, 14.5, 30.3]);
  rotate(-90) ducts(Y - BEND, SHORT_BAYS, X, [-19.5, -7.2, 7.2, 19.5]);
}
for (c = CHIMNEYS) translate(c) {
  material(ROOFING) turned([[3.6, FLAT - 0.3], [3.5, FLAT + 0.5], [2.75, FLAT + 1.3], [2.75, FLAT + 1.75], [2.1, FLAT + 2.3], [1.5, FLAT + 2.9], [1.45, FLAT + 3.3], [0, FLAT + 3.3]], 16);
  material("weathered-lead") translate([0, 0, FLAT + 3]) cylinder(h = CHIMNEY_TOP - FLAT - 3.1, r = 1.16, $fn = 16);
  material(METAL) {
    for (a = [0:7]) rotate(a * 45) translate([1.17, 0, FLAT + 3.2]) box([-0.04, -0.05, 0], [0.05, 0.05, CHIMNEY_TOP - FLAT - 3.4]);
    for (z = [FLAT + 3.3, FLAT + 4.5, FLAT + 5.7, CHIMNEY_TOP - 1]) translate([0, 0, z]) cylinder(h = 0.12, r = 1.24, $fn = 16);
    translate([0, 0, CHIMNEY_TOP - 0.5]) cylinder(h = 0.5, r = 1.32, $fn = 16);
    for (z = [FLAT + 0.9, FLAT + 1.5]) translate([0, 0, z]) cylinder(h = 0.12, r = z > FLAT + 1 ? 2.85 : 3.2, $fn = 16);
  }
}

// ---- the courtyard, with its glass vault
material("pale-gravel") translate([-YARD[0], -YARD[1], DEEP]) cube([2 * YARD[0], 2 * YARD[1], 1.9 - DEEP]);
material(GLASS) translate([-YARD[0], 0, 0]) rotate([90, 0, 90]) linear_extrude(2 * YARD[0]) difference() {
  polygon([for (i = [0:12]) let (a = 180 * i / 12) [YARD[1] * cos(a), 11.1 + 6.4 * sin(a)]]);
  polygon([for (i = [0:12]) let (a = 180 * i / 12) [(YARD[1] - 0.15) * cos(a), 11 + 6.3 * sin(a)]]);
}
material("timber") for (k = [0:12]) for (i = [0:11]) let (x = -YARD[0] + 0.2 + k * (2 * YARD[0] - 0.4) / 12, p = function(j) [x, YARD[1] * cos(180 * j / 12), 11.2 + 6.45 * sin(180 * j / 12)]) bar(p(i), p(i + 1), 0.24);
// its windows
for (s = [0, 1]) rotate(s * 180) for (i = [0:3]) material(GLASS) { translate([-YARD[0] + 1, YARD[1] - 0.05, ARCH + 0.9 + i * FLOOR]) cube([2 * YARD[0] - 2, 0.1, 2]); translate([-YARD[0] - 0.05, -YARD[1] + 1, ARCH + 0.9 + i * FLOOR]) cube([0.1, 2 * YARD[1] - 2, 2]); }

// ---- glass canopies over the doors on Bridge Street and the Embankment
module canopy(wide) {
  material("aluminium") for (i = [0:6]) let (x = -wide / 2 + i * wide / 6) { bar([x, 0, 5.05], [x, -2.1, 5.5], 0.09); bar([x, 0, 6.6], [x, -1.7, 5.45], 0.05); }
  material(GLASS) translate([0, 0, 5.12]) rotate([-12, 0, 0]) box([-wide / 2 - 0.3, -2.3, 0], [wide / 2 + 0.3, -0.1, 0.05]);
}
translate([-0.2, -Y, 0]) canopy(12);
translate([X, 0, 0]) rotate(90) canopy(12);
