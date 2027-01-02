use <openheritage-1.scad>

// Walls from OpenStreetMap. Ridge, eaves, towers, the western range and the line of its
// buttresses are from the 2012 laser survey. The north front follows Commons 82394053, and the
// western side 54386996 and 138046542. Heights that the survey doesn't give are scaled from those.
HALF = 12;
EAVES = 10.9;
RIDGE = 26.6;
NORTH = 37.5;
GABLE = 35.4;     // the survey puts the gable behind the fronts of the towers, over a porch 3 m deep
SOUTH = -40;
YARD = -3;       // the ground on the west is lower
STONE = "pale-golden-stone";
TRIM = "smooth-buff-stone";
GLASS = "leaded-panes";
GOLD = "gold-leaf";

// An outline drawn across and up, as thick as from `back` to `front` metres out from a wall that faces south.
module plate(back, front) translate([0, -back, 0]) rotate([90, 0, 0]) linear_extrude(front - back) children();
module light(w, z, h, n = 4) translate([0, z]) arch("pointed", w, h, w * 0.7, $fn = n);
module lozenge(w, h) polygon([[0, -h / 2], [w / 2, 0], [0, h / 2], [-w / 2, 0]]);
module octagon(r, h, top = -1) rotate(22.5) cylinder(r1 = r / cos(22.5), r2 = (top < 0 ? r : top) / cos(22.5), h = h, $fn = 8);
module fleuron(s) {
  cylinder(r1 = 0, r2 = 0.42 * s, h = 0.55 * s, $fn = 4);
  translate([0, 0, 0.55 * s]) cylinder(r1 = 0.42 * s, r2 = 0, h = 0.65 * s, $fn = 4);
}

// A window of two lights under a hood, in a plate of stone that stands proud of the wall.
module pair(w, z, h) {
  material(GLASS) plate(-0.1, 0.05) light(w, z, h);
  material(TRIM) {
    plate(-0.05, 0.14) difference() {
      light(w, z, h);
      for (s = [-1, 1]) translate([s * w * 0.25, 0]) light(w * 0.4, z + 0.1, h * 0.72);
      translate([0, z + h * 0.84]) lozenge(w * 0.25, h * 0.18);
    }
    plate(-0.05, 0.3) difference() { light(w + 0.55, z, h + 0.35); light(w, z - 0.1, h + 0.1); }
    plate(-0.05, 0.35) translate([-w / 2 - 0.3, z - 0.25]) square([w + 0.6, 0.25]);
  }
}

// A spire with leaves up its edges, on a square or an octagon.
module spirelet(r, h, sides = 4) material(TRIM) {
  rotate(180 / sides) cylinder(r1 = r, r2 = r * 0.12, h = h, $fn = sides);
  for (a = [0 : 360 / sides : 359], k = [0.12 : 0.2 : 0.8]) rotate(a + 180 / sides) translate([r * (1.04 - 0.88 * k), 0, h * k]) rotate([0, 50, 0]) fleuron(r * 0.42);
  translate([0, 0, h * 0.95]) fleuron(r * 0.9);
}

// ---- The hall ----

house([-HALF, SOUTH], [HALF, GABLE - 0.6], EAVES, RIDGE, STONE, "dark-slate", along = "y", base = YARD);
for (s = [-1, 1]) {
  // A parapet with small battlements, and windows high in the wall.
  material(TRIM) translate([s * (HALF + 0.05) - 0.3, SOUTH, EAVES - 0.5]) cube([0.6, 72.5, 0.9]);
  material(STONE) for (i = [0 : 23]) translate([s * (HALF + 0.05) - 0.25, SOUTH + 0.6 + i * 3.02, EAVES + 0.3]) cube([0.5, 1.5, 0.8]);
}
for (i = [0 : 5]) translate([-HALF, -35.2 + 12 * i + 0.3, 0]) rotate(-90) for (x = [-2.6, 2.6]) translate([x, 0, 0]) pair(1.9, 7.5, 2.7);
// The vent on the ridge.
translate([0, -20, 0]) {
  material("lead") { translate([-1.6, -1.8, 24.5]) cube([3.2, 3.6, 5]); translate([0, 0, 29.5]) rotate(45) cylinder(r1 = 2.7, r2 = 0.1, h = 1.9, $fn = 4); }
  material("shadow") for (s = [-1, 1]) translate([s * 1.6 - 0.03, -1.4, 27]) cube([0.06, 2.8, 2]);
}

// ---- The north front ----

translate([0, GABLE, 0]) rotate(180) {
  gable = [[-7.6, -1], [7.6, -1], [7.6, 16.6], [0, 27.2], [-7.6, 16.6]];
  material(GLASS) plate(-0.3, -0.15) arch("pointed", 8.7, 18.6, 5.2, $fn = 16);
  material(STONE) plate(-0.9, 0.2) difference() {
    polygon(gable);
    translate([0, 7.6]) arch("pointed", 8.6, 11, 5.2, $fn = 16);
    arch("pointed", 4.6, 5.2, 2, $fn = 12);
  }
  // The great window: nine lights in three storeys, with two strong mullions.
  material(TRIM) {
    plate(-0.25, 0) difference() {
      translate([0, 7.5]) arch("pointed", 8.7, 11.2, 5.2, $fn = 16);
      for (i = [-4 : 4]) translate([i * 0.95, 0]) {
        light(0.76, 7.8, 2.7, 2);
        light(0.76, 10.8, abs(i) == 4 ? 2.2 : 2.5, 2);
        if (abs(i) < 4) light(0.72, 13.6, abs(i) == 3 ? 1.2 : 1.9, 2);
        if (abs(i) < 2) light(0.72, 15.8, 1.7 - abs(i) * 0.45, 2);
      }
      for (s = [-1, 1]) translate([s * 1.95, 16.05]) lozenge(0.8, 0.9);
    }
    for (x = [-1.43, 1.43]) translate([x - 0.11, -0.12, 7.6]) cube([0.22, 0.4, 9]);
    plate(0.1, 0.5) difference() { translate([0, 7.5]) arch("pointed", 9.6, 11.8, 5.7, $fn = 16); translate([0, 7.4]) arch("pointed", 8.6, 11.3, 5.2, $fn = 16); }
    // Coping up the gable, with leaves.
    for (s = [-1, 1]) {
      bar([s * 7.6, -0.1, 16.8], [0, -0.1, 27.4], 0.55);
      for (k = [0.1 : 0.1 : 0.9]) translate([s * 7.6 * (1 - k), -0.1, 17.1 + 10.6 * k]) fleuron(0.8);
    }
  }
  // The porch, with a row of panels over the arch.
  material(STONE) plate(0, 2.9) difference() {
    translate([-7.4, -1]) square([14.8, 7.3]);
    arch("pointed", 4.8, 5.3, 2.1, $fn = 12);
  }
  material(TRIM) {
    plate(2.8, 3.15) difference() { arch("pointed", 5.9, 6, 2.6, $fn = 12); translate([0, -0.1]) arch("pointed", 4.8, 5.4, 2.1, $fn = 12); }
    plate(2.7, 3.1) difference() {
      translate([-7.5, 5.5]) square([15, 1.6]);
      for (i = [-6.5 : 6.5]) translate([i * 1.05, 0]) light(0.6, 5.7, 1.15, 2);
    }
    translate([-7.5, -3.2, 7.1]) cube([15, 3.3, 0.2]);
    for (s = [-1, 1], x = [3.7, 5, 6.3]) translate([s * x, -2.9, 0]) plate(-0.1, 0.12) difference() { light(1.05, 1, 4.2); light(0.75, 1.1, 3.9); }
  }
  material("door") plate(-0.3, -0.1) arch("pointed", 4.7, 5.25, 2, $fn = 12);
  // The tall pinnacle on the gable, with a niche in each side.
  translate([0, 0.9, 26.2]) {
    material(TRIM) {
      octagon(0.85, 5.4);
      for (z = [0.9, 5]) translate([0, 0, z]) octagon(1.05, 0.3);
      for (a = [22.5 : 45 : 360]) rotate(a) translate([0.95, 0, 1]) cylinder(r1 = 0.12, r2 = 0.03, h = 5.6, $fn = 4);
    }
    material("shadow") for (a = [0 : 90 : 270]) rotate(a) plate(0.8, 0.88) light(0.42, 1.6, 2.8);
    translate([0, 0, 5.2]) spirelet(0.85, 4.1, 8);
  }
}

// The two towers, each with a stair turret at its outer corner.
for (s = [-1, 1]) translate([s * 10.9, NORTH, 0]) {
  wall = [[-3.5, -4.5], [3.5, -4.5], [3.5, 3.8], [-3.5, 3.8]];
  material(STONE) {
    translate([-3.5, -4.5, YARD]) cube([7, 8.3, 19.3 - YARD]);
    battlements(wall, 0.6, 19, 19.5, 20.5, closed = true);
    translate([s * 3.1, 3.4, YARD]) octagon(1.35, 21.6 - YARD);
    translate([s * 3.1, 3.4, 21.5]) for (a = [0 : 45 : 315]) rotate(a) translate([-0.35, -1.35, 0]) cube([0.7, 0.35, 0.7]);
  }
  material(TRIM) for (z = [1, 7.1, 13.2, 18.6]) {
    translate([-3.68, -4.6, z]) cube([7.36, 8.6, 0.32]);
    translate([s * 3.1, 3.4, z]) octagon(1.53, 0.32);
  }
  for (a = [180, s * 90]) rotate(a) translate([0, a == 180 ? -3.8 : -3.5, 0]) {
    pair(1.5, 9, 2.6);
    pair(1.5, 15, 2.6);
    if (a == 180) for (x = [-2.1, 2.1]) translate([x * 0.95, 0, 0]) material(TRIM) {
      // Statues under canopies, on each side of the window.
      translate([0, -0.25, 8]) cylinder(r1 = 0.1, r2 = 0.45, h = 0.9, $fn = 6);
      translate([0, -0.25, 8.9]) cylinder(r1 = 0.28, r2 = 0.2, h = 1.6, $fn = 6);
      translate([0, -0.25, 10.45]) sphere(r = 0.18, $fn = 6);
      translate([0, -0.25, 11.2]) cylinder(r1 = 0.5, r2 = 0.05, h = 1.9, $fn = 6);
    }
  }
}

// ---- The western range ----

lean_to([-19, -38], [-12, 23], 7, 7.6, STONE, "lead", up = "+x", base = YARD);
material(TRIM) for (z = [2.3, 6.7]) translate([-19.15, -38, z]) cube([0.4, 61, 0.28]);
for (y = [-41 : 12 : 20]) translate([-19, y + 12 - 6, 0]) rotate(-90) for (x = [-2.9, 0.1, 3.1]) translate([x, 0, 0]) {
  pair(1.5, 3.1, 2.7);
  pair(1.7, -2.2, 2.9);
}
// Large buttresses with pinnacles, and the flying arches to the wall of the hall.
for (y = [-29 : 12 : 20]) translate([0, y, 0]) {
  material(STONE) {
    translate([-21.6, -1.2, YARD]) cube([3.4, 2.4, 5.5]);
    translate([-21.2, -1.05, 2.4]) cube([3, 2.1, 4.1]);
    translate([-20.9, -0.95, 6.4]) cube([2.6, 1.9, 3]);
    translate([0, 0.5, 0]) rotate([90, 0, 0]) linear_extrude(1) difference() {
      polygon([[-18.6, 7], [-11.8, 7], [-11.8, 10.9], [-18.6, 8.6]]);
      translate([-14.9, 6.4]) scale([1, 0.55]) circle(3, $fn = 20);
    }
  }
  material(TRIM) {
    for (z = [2.4, 6.3, 9.2]) translate([-21.5 + z * 0.06, -1.2 + z * 0.015, z]) cube([3.1, 2.4 - z * 0.03, 0.25]);
    for (a = [0 : 90 : 270]) translate([-19.6, 0, 0]) rotate(a) plate(0.9, 1.15) polygon([[-1, 9.4], [1, 9.4], [0, 11.3]]);
  }
  translate([-19.6, 0, 9.4]) spirelet(1.25, 4.8);
}
// The range round the cloister, which comes forward to the west.
house([-33.5, 23], [-14, 34], 7, 11.1, STONE, "lead", along = "x", base = YARD);
for (i = [0 : 4]) translate([-31 + i * 3.7, 0, 0]) {
  translate([0, 34, 0]) rotate(180) { pair(1.9, 3.2, 2.7); material(TRIM) translate([1.85 - 0.3, -0.5, -1]) cube([0.6, 0.55, 6.8]); }
  translate([0, 23, 0]) { pair(1.9, 3.2, 2.7); material(TRIM) translate([1.85 - 0.3, -0.5, YARD]) cube([0.6, 0.55, 8.8]); }
}
translate([-33.5, 28.5, 0]) rotate(-90) for (x = [-2.7, 0, 2.7]) translate([x, 0, 0]) pair(1.7, 3.2, 2.9);
material(TRIM) for (z = [2.3, 6.6]) translate([-33.7, 22.8, z]) cube([20, 11.4, 0.28]);
