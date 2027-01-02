use <openheritage-1.scad>

// The stone tower over the Central Lobby. Widths and the parapet at 49.5 m are from the 2012
// laser survey, in one-metre rings. Everything above is scaled from them with Commons 114104406
// and 35774975, and that puts the tip at 80 m. The 91 m that is often published doesn't fit
// the survey, or the towers beside it in Commons 150464407.
// Overlap pieces of two materials: a gap between them leaves the hidden faces in.
TIP = 80;
WALL = 5.1;   // from the middle to the sides of the octagon
UPPER = 2.95; // the same for the lantern above
STONE = "pale-golden-stone";
TRIM = "smooth-buff-stone";
GLASS = "leaded-panes";
GOLD = "gold-leaf";

module plate(back, front) translate([0, -back, 0]) rotate([90, 0, 0]) linear_extrude(front - back) children();
module light(w, z, h) translate([0, z]) arch("pointed", w, h, w * 0.8, $fn = 4);
module lozenge(w, h) polygon([[0, -h / 2], [w / 2, 0], [0, h / 2], [-w / 2, 0]]);
module octagon(r, h, top = -1) rotate(22.5) cylinder(r1 = r / cos(22.5), r2 = (top < 0 ? r : top) / cos(22.5), h = h, $fn = 8);
module fleuron(s) {
  cylinder(r1 = 0, r2 = 0.42 * s, h = 0.55 * s, $fn = 4);
  translate([0, 0, 0.55 * s]) cylinder(r1 = 0.42 * s, r2 = 0, h = 0.65 * s, $fn = 4);
}
module faces() for (a = [0 : 45 : 315]) rotate(a) children();
module angles() for (a = [22.5 : 45 : 360]) rotate(a) children();

// A shaft that ends in a spike with leaves up it.
module needle(r, low, high) {
  h = high - low;
  material(TRIM) {
    translate([0, 0, low]) octagon(r, h * 0.72);
    for (z = [0.35, 0.7]) translate([0, 0, low + h * z]) octagon(r * 1.35, 0.3);
    translate([0, 0, low + h * 0.72]) octagon(r * 1.1, h * 0.25, 0.04);
    for (a = [0 : 90 : 270], z = [0.76, 0.84]) rotate(a) translate([r * (1.1 - (z - 0.72) * 3.2), 0, low + h * z]) fleuron(r * 0.9);
  }
  material(GOLD) translate([0, 0, high - 0.55]) fleuron(0.6);
}

// A stage with two windows in each side, glazed or open.
module stage(r, low, high, foot, head, wide, glass) {
  face = r * tan(22.5);
  material(glass) translate([0, 0, low]) octagon(r - 0.45, high - low - 0.2);
  faces() {
    material(STONE) plate(r - 0.5, r) difference() {
      translate([-face, low]) square([2 * face, high - low]);
      for (s = [-1, 1]) translate([s * face * 0.43, 0]) light(wide, foot, head - foot);
    }
    for (s = [-1, 1]) translate([s * face * 0.43, 0, 0]) material(TRIM) plate(r - 0.46, r - 0.2) difference() {
      light(wide + 0.1, foot - 0.05, head - foot + 0.1);
      tall = head - foot;
      for (x = [-1, 1], t = tall > 9 ? [[0.02, 0.24], [0.3, 0.3], [0.64, 0.25]] : [[0.03, 0.4], [0.47, 0.38]])
        translate([x * wide * 0.25, 0]) light(wide * 0.4, foot + tall * t[0], tall * t[1]);
      translate([0, head - wide * 0.55]) lozenge(0.4, 0.55);
    }
  }
}

module pierced(r, z, h) faces() material(TRIM) plate(r - 0.3, r) difference() {
  face = r * tan(22.5);
  translate([-face, z]) square([2 * face, h]);
  for (i = [-2 : 2]) translate([i * face * 0.38, 0]) light(face * 0.2, z + 0.2, h - 0.4);
}

// The shoulders, which the survey shows over the lobby.
material(STONE) octagon(10.25, 24);
material("lead") {
  translate([0, 0, 23.9]) octagon(10.2, 0.4);
  translate([0, 0, 24]) octagon(8.5, 9, 6);
}
material(TRIM) translate([0, 0, 23.7]) octagon(10.5, 0.5);
faces() {
  // A small gabled light on each slope.
  material(TRIM) plate(6.2, 8.05) polygon([[-0.9, 26], [0.9, 26], [0.9, 28.2], [0, 29.8], [-0.9, 28.2]]);
  material("shadow") plate(7.95, 8.1) light(1, 26.3, 2.3);
}

stage(WALL, 31, 49, 34.6, 47.6, 1.25, GLASS);
material(TRIM) for (z = [33.4, 48.3]) translate([0, 0, z]) octagon(WALL + 0.3, 0.4);
pierced(WALL + 0.15, 48.6, 1.4);
angles() {
  // Buttresses, each with a tall pinnacle that stands a little clear of the wall.
  material(STONE) translate([WALL / cos(22.5) - 0.3, -0.35, 28]) cube([0.95, 0.7, 20.5]);
  translate([WALL / cos(22.5) + 0.75, 0, 0]) needle(0.34, 29, 51.8);
  translate([WALL / cos(22.5) - 0.1, 0, 0]) needle(0.36, 46, 55);
  material(TRIM) bar([WALL / cos(22.5) + 0.75, 0, 43], [WALL / cos(22.5), 0, 45], 0.25);
}

// Steps of stone up to the lantern, with little gabled openings.
material(STONE) {
  translate([0, 0, 48.6]) octagon(WALL - 0.2, 5.6, UPPER + 0.2);
  for (i = [0 : 4]) translate([0, 0, 49.1 + i]) octagon(WALL - 0.25 - i * 0.36, 0.35);
}
faces() {
  material(TRIM) plate(3.2, 4) polygon([[-0.5, 50.6], [0.5, 50.6], [0.5, 52.4], [0, 53.4], [-0.5, 52.4]]);
  material("shadow") plate(3.95, 4.05) light(0.5, 50.9, 1.7);
}

stage(UPPER, 53.6, 62.4, 55.2, 61.2, 0.85, "shadow");
material(TRIM) for (z = [54.3, 62]) translate([0, 0, z]) octagon(UPPER + 0.22, 0.35);
pierced(UPPER + 0.1, 62.2, 0.9);
angles() {
  translate([UPPER / cos(22.5) + 0.1, 0, 0]) needle(0.24, 52, 65);
  translate([UPPER / cos(22.5) + 0.85, 0, 0]) needle(0.18, 51.5, 62.5);
  material(TRIM) for (z = [55.8, 60]) bar([UPPER / cos(22.5) + 0.85, 0, z], [UPPER / cos(22.5), 0, z + 0.4], 0.14);
}

// The spire.
SPIRE = [[62.4, 2.35], [65.6, 2.05], [66, 1.75], [70.4, 1.15], [74.6, 0.6], [77.4, 0.22]];
function at(z) = lookup(z, SPIRE);
material(STONE) for (i = [0 : 4]) translate([0, 0, SPIRE[i][0]]) octagon(SPIRE[i][1], SPIRE[i + 1][0] - SPIRE[i][0], SPIRE[i + 1][1]);
material(TRIM) {
  for (z = [65.4, 70.3, 74.5]) translate([0, 0, z]) octagon(at(z) + 0.16, 0.35);
  angles() {
    translate([1.95, 0, 63]) cylinder(r = 0.2, h = 3, $fn = 4);
    for (k = [0 : 13]) let (z = 66.4 + k * 0.8) translate([at(z) / cos(22.5) + 0.02, 0, z]) rotate([0, 55, 0]) fleuron(0.34);
  }
}
material(GOLD) translate([0, 0, 77.2]) turned([[0.24, 0], [0.5, 0.35], [0.5, 0.6], [0.16, 0.85], [0.08, 1.2], [0.07, 2.2], [0.16, 2.4], [0, TIP - 77.2]], sides = 8);
