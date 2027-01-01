// The Campanile. Lengths are in metres, and zero is the ground at the middle of the tower, 6.75 m above sea level.
// The belfry roof is from the laser points. Widths and heights below it come from a photograph that looks up at the tower,
// whose camera was worked out from that roof. The photographs show two of the four
// sides, which are alike, so the other two are drawn the same.

use <openheritage-1.scad>

STOCK = "yellow-brick";
RED = "brick";
COPPER = "verdigris";

SHAFT = 2.55;        // from the middle to a wall. OpenStreetMap has 2.45
RECESS = 0.12;
PANELS = [-1.07, 0, 1.07];
PANEL = 0.73;        // how wide each tall panel is
PANEL_TOP = 19.8;
FOOT = 1.2;          // a thicker foot, from an old print
CORBELS = 21.7;      // the foot of the stone corbels
CORNICE = 22.75;     // the top of the cornice
OUT = 0.36;
BELFRY = 2.38;       // from the middle to a side of the belfry
BELFRY_ARCH = 26.7;
BELFRY_SILL = 24.05;
EAVE = 28.2;         // laser
EAVE_OUT = 2.85;     // laser
CAP = 28.97;         // laser: where the slope meets the little cap
TOP = 29.5;          // laser

module octagon(r) { rotate(22.5) circle(r / cos(22.5), $fn = 8); }
module four() for (a = [0 : 90 : 270]) rotate(a) children();
module eight() for (a = [0 : 45 : 315]) rotate(a) children();
// A flat drawing on a wall, whose face is `at` from the middle
module face(at, thick) translate([0, -at + thick, 0]) rotate([90, 0, 0]) linear_extrude(thick) children();
module ring(w, top, wide) translate([0, top - w / 2]) intersection() {
  difference() { circle(w / 2 + wide, $fn = 20); circle(w / 2, $fn = 20); }
  translate([-5, 0]) square([10, 5]);
}

// An iron window in the middle panel, with a stone sill and an arch of grey brick
module iron_window(w, sill, top) {
  material("shadow") face(SHAFT - RECESS + 0.01, 0.05) translate([0, sill]) arch("round", w, top - sill, $fn = 16);
  material("black-iron") face(SHAFT - RECESS + 0.04, 0.05) {
    intersection() {
      translate([0, sill]) arch("round", w, top - sill, $fn = 16);
      union() {
        difference() { translate([-w, sill - 1]) square([2 * w, 9]); offset(-0.035) translate([0, sill]) arch("round", w, top - sill, $fn = 16); }
        translate([-0.015, sill]) square([0.03, top - sill - w / 3]);
        for (k = [1 : 3]) translate([-w / 2, sill + k * (top - sill - w / 2) / 3 - 0.015]) square([w, 0.03]);
      }
    }
  }
  material("dark-brown-brick") face(SHAFT - RECESS + 0.05, 0.08) intersection() { ring(w, top, 0.25); translate([-PANEL / 2, 0]) square([PANEL, 40]); }
  material("weathered-stone") box([-PANEL / 2, -SHAFT - 0.02, sill - 0.12], [PANEL / 2, -SHAFT + 0.2, sill]);
}

// The shaft: a core, with a skin on each side that leaves the three tall panels open
material(STOCK) {
  core = SHAFT - RECESS;
  box([-core, -core, -0.5], [core, core, CORNICE - 0.1]);
  four() face(SHAFT, RECESS + 0.05) difference() {
    translate([-SHAFT, -0.5]) square([2 * SHAFT, CORNICE + 0.3]);
    for (x = PANELS) translate([x, FOOT]) arch("round", PANEL, PANEL_TOP - FOOT, $fn = 20);
  }
}
material(STOCK) { linear_extrude(1.0) square(2 * SHAFT + 0.24, center = true); translate([0, 0, -0.5]) linear_extrude(0.6) square(2 * SHAFT + 0.24, center = true); translate([0, 0, 0.99]) linear_extrude(FOOT - 0.99, scale = SHAFT / (SHAFT + 0.12)) square(2 * SHAFT + 0.24, center = true); }
four() {
  material(RED) face(SHAFT + 0.012, 0.05) difference() {
    for (x = PANELS) translate([x, 0]) ring(PANEL, PANEL_TOP, 0.3);
    for (x = PANELS) translate([x, 1]) arch("round", PANEL, PANEL_TOP - 1, $fn = 20);
  }
  iron_window(0.62, 2.85, 4.15);
  iron_window(0.64, 14.1, 15.35);

  // Seven little red arches on stone corbels
  w = 2 * (SHAFT + 0.2) / 7.35;
  material(RED) face(SHAFT + 0.2, 0.3) difference() {
    translate([-SHAFT - 0.2, CORBELS + 0.2]) square([2 * SHAFT + 0.4, CORNICE - CORBELS - 0.25]);
    for (i = [-3 : 3]) translate([i * w, CORBELS + 0.1]) arch("round", w * 0.66, 0.42, $fn = 12);
  }
  material("brown-sandstone") for (i = [-4 : 3]) let (x = (i + 0.5) * w) {
    box([x - w * 0.19, -SHAFT - 0.21, CORBELS + 0.12], [x + w * 0.19, -SHAFT + 0.05, CORBELS + 0.24]);
    box([x - w * 0.13, -SHAFT - 0.12, CORBELS], [x + w * 0.13, -SHAFT + 0.05, CORBELS + 0.13]);
  }
  // Courses set on edge and cornerwise under the cornice
  n = 26;
  p = 2 * (SHAFT + 0.24) / n;
  material(RED) for (i = [0 : n - 1]) let (x = -SHAFT - 0.24 + (i + 0.5) * p) box([x - p * 0.27, -SHAFT - 0.26, CORNICE - 0.33], [x + p * 0.27, -SHAFT - 0.1, CORNICE - 0.25]);
  material(RED) for (i = [0 : n - 1]) let (x = -SHAFT - 0.24 + (i + 0.5) * p)
    translate([0, 0, CORNICE - 0.25]) linear_extrude(0.16) polygon([[x - p / 2, -SHAFT - 0.15], [x, -SHAFT - 0.3], [x + p / 2, -SHAFT - 0.15]]);
}
material(RED) translate([0, 0, CORNICE - 0.12]) linear_extrude(0.09) square(2 * (SHAFT + OUT - 0.04), center = true);
// Its sheet metal top, which slopes up to the belfry
material("lead") {
  translate([0, 0, CORNICE - 0.03]) linear_extrude(0.06) square(2 * (SHAFT + OUT), center = true);
  translate([0, 0, CORNICE + 0.02]) linear_extrude(0.3, scale = 0.8) square(2 * (SHAFT + OUT - 0.02), center = true);
}

// The belfry: eight sides, each with an open arch
material(STOCK) difference() {
  translate([0, 0, CORNICE - 0.1]) linear_extrude(EAVE - CORNICE) octagon(BELFRY);
  translate([0, 0, CORNICE + 0.35]) linear_extrude(EAVE) octagon(BELFRY - 0.45);
  eight() translate([0, -BELFRY + 0.8, 0]) rotate([90, 0, 0]) linear_extrude(1) translate([0, BELFRY_SILL]) arch("round", 0.9, BELFRY_ARCH - BELFRY_SILL, $fn = 14);
}
// Its foot, and the round flue that stands inside it
material(STOCK) translate([0, 0, CORNICE - 0.1]) linear_extrude(0.75) octagon(BELFRY + 0.1);
material("dark-brick") translate([0, 0, CORNICE]) cylinder(r = 1.05, h = EAVE - CORNICE, $fn = 14);
material("black-iron") eight() for (z = [0.45, 0.95]) translate([-0.5, -BELFRY + 0.2, BELFRY_SILL + z]) cube([1, 0.04, 0.04]);
material("lead") eight() box([-0.5, -BELFRY - 0.06, BELFRY_SILL - 0.08], [0.5, -BELFRY + 0.1, BELFRY_SILL]);
side = BELFRY * tan(22.5);
eight() {
  material(RED) {
    face(BELFRY + 0.015, 0.06) ring(0.9, BELFRY_ARCH, 0.28);
    face(BELFRY + 0.12, 0.2) difference() {
      translate([-side - 0.05, EAVE - 0.85]) square([2 * side + 0.1, 0.5]);
      for (i = [-2 : 2]) translate([i * 0.38, EAVE - 0.86]) arch("round", 0.25, 0.25, $fn = 10);
    }
  }
  material("brown-sandstone") for (i = [-3 : 2]) box([(i + 0.5) * 0.38 - 0.065, -BELFRY - 0.13, EAVE - 0.95], [(i + 0.5) * 0.38 + 0.065, -BELFRY + 0.05, EAVE - 0.8]);
}
material(RED) for (k = [0 : 2]) translate([0, 0, EAVE - 0.4 + k * 0.12]) linear_extrude(0.13) octagon(BELFRY + 0.16 + k * 0.07);

// Its low roof, with a green metal edge
material(COPPER) translate([0, 0, EAVE - 0.12]) linear_extrude(0.14) octagon(EAVE_OUT);
material(COPPER) {
  translate([0, 0, EAVE + 0.01]) linear_extrude(CAP - EAVE, scale = 0.65 / EAVE_OUT) octagon(EAVE_OUT - 0.02);
  for (a = [22.5 : 45 : 337.5]) rotate(a) bar([EAVE_OUT / cos(22.5) - 0.05, 0, EAVE + 0.02], [0.7, 0, CAP], 0.07);
}
// The brick cap with its lead top, and the end of the flue
material("lead") { translate([0, 0, CAP - 0.3]) linear_extrude(0.36) octagon(0.85); translate([0, 0, CAP + 0.2]) linear_extrude(0.1) octagon(0.8); }
material(STOCK) translate([0, 0, CAP]) linear_extrude(0.25) octagon(0.7);
material("iron") translate([0, 0, CAP + 0.2]) cylinder(r = 0.35, h = TOP - CAP - 0.2, $fn = 12);

// The pipe down the south side
material(COPPER) {
  box([1.53, -SHAFT - 0.07, FOOT - 0.1], [1.6, -SHAFT + 0.02, CORBELS + 0.1]);
  bar([1.565, -SHAFT - 0.03, CORBELS + 0.05], [1.565, -SHAFT - 0.25, CORBELS + 0.3], 0.07);
  box([1.53, -SHAFT - 0.29, CORBELS + 0.28], [1.6, -SHAFT - 0.22, CORNICE - 0.05]);
}
