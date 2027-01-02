// St Giles' Church, Croxden. Lengths are in metres, and zero is the ground at the point in the building file. x runs from the
// west front to the east end, and y from the south side to the north.
//
// The outline, the roofs and the top of the bell gable are from the laser survey. Windows and doors are from photographs of
// the south-west and the north sides.

use <openheritage-1.scad>

WALL = "brown-rubble";
DRESSED = "brown-sandstone";      // the smoother stone of copings, windows and arches
ROOF = "dark-slate";

LONG = 21;
WIDE = 6.4;
JOIN = 12.6;                       // where the nave ends and the chancel begins
EAVES = 4.35;
NAVE = 8.8;
CHANCEL = 8.45;
MID = WIDE / 2;

// The end of a roof as a wall: [half its width, the height of its eaves, the height of its ridge]
module end(half, eaves, ridge, thick, up = 0) slab(thick) polygon([[-half, -0.8], [half, -0.8], [half, eaves + up], [0, ridge + up], [-half, eaves + up]]);

// A roof along x, from 0 to `long`, as two slopes of slate with a red tile ridge
module slates(long, half, eaves, ridge, over = 0.22) {
  drop = (ridge - eaves) / half * over;
  material(ROOF) rotate([90, 0, 90]) linear_extrude(long) polygon([[-half - over, eaves - drop], [0, ridge], [half + over, eaves - drop],
    [half + over, eaves - drop + 0.16], [0, ridge + 0.18], [-half - over, eaves - drop + 0.16]]);
  material("dull-clay-tile") translate([0, -0.1, ridge + 0.1]) cube([long, 0.2, 0.16]);
}

// A stone coping over the end of a roof, `thick` along x
module coping(half, eaves, ridge, thick = 0.4) material(DRESSED) rotate([90, 0, 90]) linear_extrude(thick) difference() {
  polygon([[-half - 0.3, eaves - 0.15], [0, ridge + 0.45], [half + 0.3, eaves - 0.15], [half + 0.1, eaves - 0.35], [-half - 0.1, eaves - 0.35]]);
  polygon([[-half, eaves - 0.5], [0, ridge - 0.1], [half, eaves - 0.5]]);
}

module cross(high = 0.8) material(DRESSED) {
  translate([-0.07, -0.07, 0]) cube([0.14, 0.14, high]);
  translate([-0.06, -high * 0.3, high * 0.55]) cube([0.12, high * 0.6, 0.14]);
}

module lancets(w, h, lights) tracery_window(w, h, lights = lights, style = lights > 1 ? "geometric" : "plain", depth = 0.25, stone = DRESSED, glass = "leaded-panes",
  ring = DRESSED, ring_width = 0.16, sill = DRESSED);

// ---- Nave and chancel ----
openings() {
  material(WALL) translate([0, MID, 0]) rotate([90, 0, 90]) linear_extrude(LONG) polygon([[-MID, -0.8], [WIDE - MID, -0.8], [WIDE - MID, EAVES], [0, CHANCEL - 0.1], [-MID, EAVES]]);
  // The north side: three windows of the nave, and two narrow ones of the chancel
  for (x = [2.3, 6.3, 10.3]) translate([x, WIDE, 1.5]) rotate(180) lancets(1, 1.95, 2);
  for (x = [14.8, 18.6]) translate([x, WIDE, 2]) rotate(180) lancets(0.5, 1.4, 1);
  // The south side, between the porch and the vestry, and east of it
  for (x = [6.6, 9.6]) translate([x, 0, 1.5]) lancets(1, 1.95, 2);
  translate([19.2, 0, 2]) lancets(0.5, 1.4, 1);
  // The west front, and the east window, which no photograph shows
  for (y = [1.3, 4.9]) translate([0, y, 2.2]) rotate(-90) lancets(0.55, 2.3, 1);
  translate([LONG, MID, 2]) rotate(90) lancets(2, 3.6, 3);
}
translate([0.35, MID, 0]) slates(JOIN - 0.3, MID + 0.05, EAVES, NAVE);
translate([JOIN, MID, 0]) slates(LONG - JOIN - 0.3, MID + 0.02, EAVES, CHANCEL);
material(WALL) {
  translate([0, MID, 0]) rotate(-90) end(MID, EAVES, NAVE, 0.5);
  translate([JOIN, MID, 0]) rotate(-90) end(MID + 0.18, EAVES, NAVE, 0.4);
}
for (x = [[0, NAVE], [JOIN, NAVE], [LONG - 0.35, CHANCEL]]) translate([x[0], MID, 0]) coping(MID, EAVES, x[1]);
translate([JOIN + 0.2, MID, NAVE + 0.4]) cross();
translate([LONG - 0.15, MID, CHANCEL + 0.4]) cross();
for (y = [0.45, WIDE - 0.45]) {                                                 // buttresses at the corners
  translate([0, y, 0]) rotate(-90) material(WALL) buttress(0.9, [[1.1, 1.8], [0.7, 3.4]]);
  translate([LONG, y, 0]) rotate(90) material(WALL) buttress(0.8, [[0.7, 1.6], [0.45, 3]]);
}
for (x = [0.45, JOIN]) translate([x, WIDE, 0]) rotate(180) material(WALL) buttress(0.8, [[0.7, 1.6], [0.45, 3.2]]);
for (p = [[4.3, WIDE + 0.1], [8.3, WIDE + 0.1], [16.7, WIDE + 0.1], [8.1, -0.1], [11.5, -0.1]]) material("black-iron") translate([p[0], p[1], -0.2]) cylinder(r = 0.06, h = EAVES - 0.1, $fn = 8);

// ---- The bell gable, on buttresses in the middle of the west front ----
translate([0.55, MID, 0]) rotate(-90) {
  for (x = [-1, 1]) translate([x * 0.85, -0.5, 0]) material(WALL) buttress(0.6, [[1.1, 2.2], [0.75, 4.4], [0.4, 6.6]]);
  material(WALL) translate([0, -0.75, 0]) slab(1) difference() {
    polygon([[-1.15, 0], [1.15, 0], [1.15, 8.3], [0.95, 8.8], [0.95, 11], [-0.95, 11], [-0.95, 8.8], [-1.15, 8.3]]);
    translate([0, 9.1]) arch("pointed", 0.8, 1.75);                             // where the bell hangs
    translate([0, 3]) arch("pointed", 0.9, 4.8);
  }
  material(WALL) translate([-0.6, -0.35, 0]) cube([1.2, 0.5, 8.2]);
  material("green-bronze") translate([0, -0.25, 9.5]) cylinder(r1 = 0.3, r2 = 0.14, h = 0.5, $fn = 12);
  material(DRESSED) translate([0, -0.25, 11]) rotate([90, 0, 90]) linear_extrude(2.1, center = true) polygon([[-0.62, 0], [0.62, 0], [0.09, 2.1], [-0.09, 2.1]]);
}
translate([0.3, MID, 13]) rotate(90) cross(0.7);

// ---- The porch ----
translate([2.6, -4.1, 0]) {
  openings() {
    material(WALL) end(2.05, 2.5, 4.35, 4.2);
    opening("pointed", 1.9, 3, depth = 0.8, fill = "black-boards", ring = "worn-red-sandstone", ring_width = 0.35, proud = 0.06);
  }
  translate([0, 0.35, 0]) rotate(90) slates(3.8, 2.05, 2.5, 4.35);
  rotate(90) coping(2.05, 2.5, 4.35);
  for (x = [-1.7, 1.7]) translate([x, 0, 0]) material(WALL) buttress(0.75, [[0.7, 1.1], [0.45, 1.9]]);
  translate([0, 0.2, 4.7]) rotate(90) cross();
}

// ---- The vestry, and its chimney ----
translate([14.1, -4.6, 0]) {
  openings() {
    material(WALL) end(2.2, 3.5, 6.1, 4.7);
    translate([-2.2, 2.9, 0.45]) rotate(-90) opening("pointed", 0.9, 2.1, depth = 0.25, fill = "black-boards", ring = DRESSED, ring_width = 0.15);
    translate([0, 0, 1.5]) lancets(1.1, 1.9, 2);
  }
  translate([0, 0.35, 0]) rotate(90) slates(5.3, 2.2, 3.5, 6.1);
  rotate(90) coping(2.2, 3.5, 6.1);
  material("worn-grey-stone") for (i = [0 : 2]) translate([-3.2 + i * 0.3, 2.3, -0.3]) cube([1.1 - i * 0.3, 1.2, 0.45 + i * 0.15]);
}
translate([16.7, -0.45, 0]) {
  material(WALL) translate([-0.45, -0.4, -0.8]) cube([0.9, 0.9, 6.8]);
  material(WALL) translate([0, 0, 5.9]) cylinder(r = 0.42, h = 2.4, $fn = 8);
  material(DRESSED) translate([0, 0, 8.1]) cylinder(r = 0.52, h = 0.3, $fn = 8);
}
