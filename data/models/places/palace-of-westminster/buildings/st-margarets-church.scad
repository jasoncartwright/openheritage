// St Margaret's Church, beside the Abbey. x runs east along the nave and y north, and zero is the middle of the nave's axis,
// 4.7 m above the sea. The plan is OpenStreetMap's, and the heights are the laser survey's.
use <openheritage-1.scad>

WALL = "portland-stone";
LEAD = "lead";
GLASS = "leaded-panes";
DEEP = -1.2;

WEST = -17.1;
EAST = 24.6;
CHANCEL = 27.2;
NAVE = 4.3;             // half its width
SOUTH = -10.6;
NORTH = 10.7;
AISLE = 9.5;            // top of the aisles' walls
HIGH = 14.7;              // top of the nave's
TOWER = [-15.1, 14.4];  // the middle of it
HALF = 3.9;
SILL = 33.8;
TOP = 34.8;

BAYS = [for (i = [0:5]) -7.6 + i * 5.7];

module low_window() translate([0, 0, 2.3]) tracery_window(3.3, 5.1, 4, "perpendicular", depth = 0.45, stone = WALL, glass = GLASS, sides = WALL, bar = 0.13);
module high_window() translate([0, 0, 10.7]) tracery_window(1.9, 2.3, 2, "perpendicular", depth = 0.35, stone = WALL, glass = GLASS, sides = WALL, bar = 0.1);

module band(from, to, low, high, out = 0.14) box([from[0] - out, from[1] - out, low], [to[0] + out, to[1] + out, high]);

// the aisles, with a low parapet and a lead roof that slopes up to the nave
module aisles() {
  openings() {
    material(WALL) {
      box([WEST, SOUTH, DEEP], [EAST, -NAVE, AISLE - 0.9]);
      box([WEST, NAVE, DEEP], [EAST, NORTH, AISLE - 0.9]);
    }
    for (x = BAYS) { stand([x, NORTH], [x - 1, NORTH]) low_window(); stand([x, SOUTH], [x + 1, SOUTH]) low_window(); }
    for (y = [-7.4, 7.4]) stand([EAST, y], [EAST, y + 1]) low_window();
    stand([WEST, -7.4], [WEST, -8.4]) low_window();
  }
  material(WALL) for (s = [1, -1]) let (out = s > 0 ? NORTH : SOUTH) {
    box([WEST, min(out, out - s * 0.4), AISLE - 1], [EAST, max(out, out - s * 0.4), AISLE]);
    for (x = [WEST, EAST - 0.4]) box([x, min(s * NAVE, out), AISLE - 1], [x + 0.4, max(s * NAVE, out), AISLE]);
    box([WEST, min(out, out + s * 0.12), AISLE - 1], [EAST, max(out, out + s * 0.12), AISLE - 0.8]);
    box([WEST, min(out, out + s * 0.15), DEEP], [EAST, max(out, out + s * 0.15), 0.9]);
    for (i = [0:6]) let (x = -10.45 + i * 5.7) if (x < EAST) stand([x, out], [x - s, out]) buttress(0.8, [[0.9, 4.6], [0.6, 8]], slope = 1.2, base = DEEP);
  }
  material(LEAD) for (s = [1, -1]) translate([WEST + 0.3, 0, 0]) rotate([90, 0, 90]) linear_extrude(EAST - WEST - 0.6)
    polygon([[s * (NAVE - 0.1), AISLE - 1.2], [s * (NORTH - 0.3), AISLE - 1.2], [s * (NORTH - 0.3), AISLE - 0.75], [s * (NAVE - 0.1), AISLE + 0.5]]);
}

// the nave and chancel, in one length, with two windows over each bay and a great one at the east end
module nave() {
  openings() {
    material(WALL) box([WEST, -NAVE, DEEP], [CHANCEL, NAVE, HIGH - 0.7]);
    for (b = BAYS, d = [-1.3, 1.3]) let (x = b + d) { stand([x, NAVE], [x - 1, NAVE]) high_window(); stand([x, -NAVE], [x + 1, -NAVE]) high_window(); }
    stand([CHANCEL, 0], [CHANCEL, 1]) translate([0, 0, 3.2]) tracery_window(5.2, 9, 5, "perpendicular", depth = 0.5, stone = WALL, glass = GLASS, sides = WALL, bar = 0.16);
    stand([WEST, 0], [WEST, -1]) translate([0, 0, 6]) tracery_window(5, 7, 5, "perpendicular", depth = 0.5, stone = WALL, glass = GLASS, sides = WALL, bar = 0.16);
  }
  material(WALL) {
    for (s = [1, -1]) box([WEST, min(s * NAVE, s * (NAVE - 0.4)), HIGH - 0.8], [CHANCEL, max(s * NAVE, s * (NAVE - 0.4)), HIGH]);
    for (s = [1, -1]) box([WEST, min(s * NAVE, s * (NAVE + 0.12)), HIGH - 0.9], [CHANCEL, max(s * NAVE, s * (NAVE + 0.12)), HIGH - 0.7]);
    // a low gable at each end
    for (x = [WEST, CHANCEL - 0.45]) translate([x, 0, 0]) rotate([90, 0, 90]) linear_extrude(0.45)
      polygon([[-NAVE, HIGH - 0.8], [NAVE, HIGH - 0.8], [NAVE, HIGH], [0, HIGH + 1.1], [-NAVE, HIGH]]);
    for (y = [-NAVE, NAVE]) translate([CHANCEL - 0.35, y, DEEP]) { box([-0.5, -0.5, 0], [0.5, 0.5, HIGH + 0.3 - DEEP]); translate([0, 0, HIGH + 0.2 - DEEP]) pinnacle(0.8, 2.2); }
  }
  material(LEAD) translate([WEST + 0.3, 0, 0]) rotate([90, 0, 90]) linear_extrude(CHANCEL - WEST - 0.6)
    polygon([[-NAVE + 0.3, HIGH - 0.9], [NAVE - 0.3, HIGH - 0.9], [NAVE - 0.3, HIGH - 0.5], [0, HIGH + 0.5], [-NAVE + 0.3, HIGH - 0.5]]);
}

module west_porch() {
  openings() {
    material(WALL) box([-21, -4.1, DEEP], [WEST + 0.1, 4.1, 5]);
    stand([-21, 0], [-21, -1]) opening("pointed", 2.6, 3.9, depth = 0.9, fill = "door", sides = WALL, ring = WALL, ring_width = 0.3);
    for (y = [-2.9, 2.9]) stand([-21, y], [-21, y - 1]) translate([0, 0, 1.4]) tracery_window(1, 2.3, 2, "perpendicular", depth = 0.3, stone = WALL, glass = GLASS, sides = WALL, bar = 0.08);
  }
  material(WALL) battlements([[WEST, -4.1], [-21, -4.1], [-21, 4.1], [WEST, 4.1]], -0.3, 4.9, 5.4, 5.9, merlon = 0.9, gap = 0.6, cap = 0.08);
}

// the low vestry by the chancel's south side
module vestry() {
  openings() {
    material(WALL) box([12.3, -15.9, DEEP], [22.4, SOUTH + 0.1, 4.4]);
    for (x = [14.3, 17.35, 20.4]) stand([x, -15.9], [x + 1, -15.9]) translate([0, 0, 1.2]) mullioned_window(1.8, 2, 3, depth = 0.2, glass = GLASS, sides = WALL);
  }
  material(WALL) box([12.2, -16, 4.3], [22.5, SOUTH + 0.1, 4.55]);
}

// one side of the tower, which faces minus y. `low` is for a side that stands clear of the church.
module tower_side(low) {
  translate([0, 0, 20.4]) tracery_window(2.7, 9.4, 3, "perpendicular", depth = 0.5, stone = WALL, glass = "louvres", sides = WALL, bar = 0.16);
  if (low) translate([0, 0, 5]) tracery_window(2.2, 5.6, 3, "perpendicular", depth = 0.4, stone = WALL, glass = GLASS, sides = WALL, bar = 0.12);
}

module sundial() translate([0, 0, 16.4]) {
  material("blue-paint") slab(0.05, 0.12) circle(1.2, $fn = 28);
  material("gold-paint") {
    slab(0, 0.17) difference() { circle(1.25, $fn = 28); circle(1.13, $fn = 28); }
    slab(0, 0.15) difference() { circle(0.68, $fn = 20); circle(0.62, $fn = 20); }
    bar([0, -0.14, 0.45], [0, -0.75, -0.25], 0.06);
  }
}

module tower_of_the_church() translate([TOWER[0], TOWER[1], 0]) {
  openings() {
    material(WALL) box([-HALF, -HALF, DEEP], [HALF, HALF, SILL - 0.4]);
    stand([0, HALF], [-1, HALF]) tower_side(true);
    stand([HALF, 0], [HALF, 1]) tower_side(false);
    stand([-HALF, 0], [-HALF, -1]) tower_side(true);
    stand([0, -HALF], [1, -HALF]) tower_side(false);
  }
  stand([0, HALF], [-1, HALF]) sundial();
  stand([HALF, 0], [HALF, 1]) sundial();
  material(WALL) {
    for (z = [1, 13.6, 18.9, 32.4]) band([-HALF, -HALF], [HALF, HALF], z, z + 0.25);
    // the carved band under the bells
    for (a = [0:90:270]) rotate(a) for (i = [-5:5]) translate([i * 0.58, -HALF, 19.5]) slab(0.02, 0.07) difference() { circle(0.26, $fn = 8); circle(0.15, $fn = 8); }
    // a square frame round each bell opening
    for (a = [0:90:270]) rotate(a) translate([0, -HALF, 20]) slab(0.02, 0.1) difference() { translate([-1.75, 0]) square([3.5, 10.4]); translate([-1.4, 0.35]) square([2.8, 9.65]); }
    battlements([[-HALF, -HALF], [HALF, -HALF], [HALF, HALF], [-HALF, HALF]], 0.4, SILL - 0.6, SILL, TOP, merlon = 0.95, gap = 0.6, closed = true, cap = 0.1);
    // the eight-sided buttresses at the corners, each with a tall pinnacle
    for (x = [-1, 1], y = [-1, 1]) translate([x * HALF, y * HALF, 0]) rotate(22.5) {
      translate([0, 0, DEEP]) cylinder(h = 19 - DEEP, r = 0.98, $fn = 8);
      translate([0, 0, 19]) cylinder(h = TOP + 0.4 - 19, r = 0.86, $fn = 8);
      for (z = [1, 13.6, 18.9, 25.5, 32.4, TOP + 0.3]) translate([0, 0, z]) cylinder(h = 0.25, r = 1.08, $fn = 8);
      translate([0, 0, TOP + 0.5]) cylinder(h = 3.3, r1 = 0.66, r2 = 0.2, $fn = 8);
      for (z = [0.9, 1.8, 2.7]) translate([0, 0, TOP + 0.5 + z]) cylinder(h = 0.14, r = 0.78 - z * 0.125, $fn = 8);
      translate([0, 0, TOP + 3.9]) sphere(0.3, $fn = 8);
    }
  }
  material(LEAD) {
    translate([0, 0, SILL - 0.45]) linear_extrude(0.12) square(2 * HALF - 0.8, center = true);
    // the open wooden turret in the middle, covered in lead
    translate([0, 0, SILL - 0.4]) cylinder(h = 2.2, r = 0.95, $fn = 8);
    for (a = [22.5:45:360]) rotate(a) bar([0.82, 0, SILL + 1.7], [0.82, 0, SILL + 4.3], 0.2);
    translate([0, 0, SILL + 4.2]) cylinder(h = 0.25, r = 1.05, $fn = 8);
    for (a = [22.5:45:360]) rotate(a) { bar([0.9, 0, SILL + 4.4], [0.62, 0, SILL + 5.5], 0.13); bar([0.62, 0, SILL + 5.5], [0.12, 0, SILL + 6.2], 0.13); }
    translate([0, 0, SILL + 6.1]) cylinder(h = 0.3, r = 0.4, $fn = 8);
  }
  material("white-paint") translate([0, 0, SILL + 6.3]) cylinder(h = 7.4, r1 = 0.08, r2 = 0.04, $fn = 6);
}

aisles();
nave();
west_porch();
vestry();
tower_of_the_church();
