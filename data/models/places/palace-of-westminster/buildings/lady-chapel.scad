// Henry VII's Lady Chapel, at the east end of Westminster Abbey. Drawn on the same axes as the nave: x runs east, y north, and
// zero is the middle of the Abbey's crossing, 4.7 m above the sea.
use <openheritage-1.scad>

WALL = "smooth-buff-stone";
TRIM = "pale-golden-stone";
PALE = "caen-stone";       // the pierced parapets, which are newer and lighter
GLASS = "diamond-leads";
DEEP = -1.6;

// Heights, from the laser survey
AISLE = 11.5;   // the lead over the aisles and the small chapels
RAIL = 12.6;    // the parapet round them
ROOF = 23.3;
RAIL_TOP = 24.9;
TIPS = 28.6;    // pinnacles over the parapet
DOMES = 21.2;   // tops of the turrets

// Plan, from OpenStreetMap
NORTH = [44.7, 48.8, 53.1, 57.4, 61.7];
SOUTH = [44.8, 49.1, 53.4, 57.65, 61.9];
TURRETS = concat([for (x = NORTH) [x, 11.05]], [[69.05, 9.8], [74.5, 4.25], [74.6, -3.55], [69.1, -9.2]], [for (x = [4:-1:0]) [SOUTH[x], -10.8]]);
EDGE = concat([[43, 11.2]], [for (t = TURRETS) t], [[43, -11]]);
HIGH = [[43.6, 6.3], [67.4, 6.45], [71.2, 2.8], [71.2, -2.3], [67.4, -5.95], [43.6, -6.05]];
MIDDLE = [57, 0.2];

function unit(v) = v / norm(v);

module ogee(radius, height, sides = 8) turned([[radius * 1.25, 0], [radius * 1.3, 0.25], [radius * 1.0, 0.5], [radius * 1.02, height * 0.22], [radius * 0.72, height * 0.42], [radius * 0.36, height * 0.62], [radius * 0.16, height * 0.85], [0.03, height]], sides);

module turret(p) translate(p) {
  material(WALL) {
    rotate(22.5) cylinder(h = 13.2 - DEEP, r = 1.2, $fn = 8);
    translate([0, 0, DEEP]) rotate(22.5) cylinder(h = 2.4 - DEEP, r = 1.42, $fn = 8);
    translate([0, 0, 13]) rotate(22.5) cylinder(h = 3.8, r = 0.98, $fn = 8);
  }
  material(TRIM) {
    for (z = [2.4, 3.9, 6.9, 9.6, 10.9, 13]) translate([0, 0, z]) rotate(22.5) cylinder(h = 0.22, r = 1.34, $fn = 8);
    // upright ribs at the corners and up each face
    for (i = [0:7]) rotate(i * 45 + 22.5) translate([1.18, 0, 4]) box([-0.06, -0.07, 0], [0.06, 0.07, 6.9]);
    for (i = [0:7]) rotate(i * 45) translate([1.11, 0, 4]) box([-0.04, -0.05, 0], [0.06, 0.05, 6.9]);
    for (i = [0:7]) rotate(i * 45 + 22.5) translate([1.06, 0, 13.2]) box([-0.1, -0.1, 0], [0.1, 0.1, 3.6]);
    translate([0, 0, 16.5]) ogee(0.92, DOMES - 16.5);
    for (i = [0:7], z = [0.3, 0.52, 0.72]) rotate(i * 45 + 22.5) translate([[1.0, 0.62, 0.34][z < 0.4 ? 0 : z < 0.6 ? 1 : 2], 0, 16.5 + z * (DOMES - 16.5)]) sphere(0.13, $fn = 4);
  }
  // little empty stands for statues, one to each side
  for (i = [0:7]) rotate(i * 45) translate([1.02, 0, 13.3]) material(TRIM) cylinder(h = 0.9, r1 = 0.2, r2 = 0.13, $fn = 6);
  // the gilded vane
  material("gilding") { translate([0, 0, DOMES - 0.1]) cylinder(h = 1.7, r = 0.035, $fn = 5); translate([0, -0.02, DOMES + 0.75]) cube([0.62, 0.04, 0.5]); translate([-0.3, -0.02, DOMES + 0.9]) cube([0.3, 0.04, 0.12]); }
}

// A parapet of pierced squares along a line, in `stand()`
module pierced(long, from, to, stone) material(stone) {
  count = max(1, round(long / 1.1)); w = long / count;
  box([0, -0.06, from], [long, 0.2, from + 0.14]); box([0, -0.1, to - 0.16], [long, 0.24, to]);
  for (i = [0:count]) box([max(0, i * w - 0.08), 0, from], [min(long, i * w + 0.08), 0.16, to]);
  high = to - from - 0.3;
  for (i = [0:count - 1]) translate([(i + 0.5) * w, 0.15, from + 0.14 + high / 2]) rotate([90, 0, 0]) linear_extrude(0.1) difference() { square([w, high], center = true); rotate(45) square(min(w, high) * 0.58, center = true); }
}

// The wall between two turrets, which swells out in a bow full of glass
module low_bay(a, b) {
  long = norm(b - a); clear = long - 2.1; out = clear > 3 ? 0.95 : 0.5;
  m = (a + b) / 2;
  translate([0, 0, 0]) stand(m, m + unit(b - a)) {
    bay(clear, out, AISLE - 0.1, WALL, "lead", rise = 0.05, foot = DEEP)
      translate([0, 0, 4]) mullioned_window(max($wide - 0.24, 0.3), 6, lights = max(1, round($wide / 0.62)), transoms = [1.5, 3, 4.5], head = clear > 3 ? "pointed" : "flat", depth = 0.16, stone = TRIM, glass = GLASS, bar = 0.1);
    material(TRIM) for (z = [2.3, 3.6, 10.35]) translate([0, -out - 0.02, z]) box([-clear * 0.28, -0.08, 0], [clear * 0.28, 0.3, 0.2]);
    translate([-clear * 0.28, -out, 0]) pierced(clear * 0.56, AISLE - 0.1, RAIL, PALE);
    for (s = [-1, 1]) stand(s < 0 ? [-clear / 2, 0] : [clear * 0.27, -out], s < 0 ? [-clear * 0.27, -out] : [clear / 2, 0]) pierced(norm([clear * 0.23, out]), AISLE - 0.1, RAIL, PALE);
  }
}

module low() {
  material(WALL) difference() {
    translate([0, 0, DEEP]) linear_extrude(AISLE - 0.15 - DEEP) polygon(concat([[42, 9]], EDGE, [[42, -9]]));
  }
  material("lead") translate([0, 0, AISLE - 0.2]) linear_extrude(0.2) polygon(concat([[42, 9]], EDGE, [[42, -9]]));
  for (i = [0:len(TURRETS) - 2]) low_bay(TURRETS[i + 1], TURRETS[i]);
}

// A tall window and the panelling over it, in `stand()`
module high_bay(width) {
  translate([0, 0, 13.3]) tracery_window(width, 7.6, width > 3 ? 5 : 4, "perpendicular", kind = "four-centred", depth = 0.45, stone = TRIM, glass = GLASS, sides = WALL, bar = 0.12, ring = TRIM, ring_width = 0.18);
}

module high() {
  walls = [for (i = [0:len(HIGH) - 2]) [HIGH[i + 1], HIGH[i]]];
  xs = [46.75, 50.95, 55.25, 59.55, 64.3];
  openings() {
    material(WALL) translate([0, 0, 9]) linear_extrude(ROOF - 9) polygon(HIGH);
    for (x = xs) { stand([x, 6.38], [x - 1, 6.38]) high_bay(3); stand([x, -6.0], [x + 1, -6.0]) high_bay(3); }
    for (i = [1:3]) let (a = walls[i][0], b = walls[i][1], m = (a + b) / 2) stand(m, m + unit(b - a)) high_bay(3.4);
  }
  material("lead") { hull() { translate([0, 0, ROOF]) linear_extrude(0.02) polygon(HIGH); translate([44, 0.1, ROOF + 1.6]) cube([24.5, 0.2, 0.02]); } }
  for (w = walls) stand(w[0], w[1]) let (long = norm(w[1] - w[0])) {
    // a band of small upright panels under the parapet
    material(TRIM) {
      box([0, -0.22, 21.5], [long, 0.02, 21.7]); box([0, -0.28, ROOF - 0.05], [long, 0.3, ROOF + 0.15]);
      for (i = [0:floor(long / 0.5)]) box([i * 0.5, -0.1, 21.7], [min(long, i * 0.5 + 0.1), 0.02, ROOF - 0.05]);
    }
    pierced(long, ROOF + 0.15, RAIL_TOP, TRIM);
  }
}

// Piers up the tall walls, with their pinnacles, and the pierced arches that lean on them from the turrets
module props() {
  feet = concat([for (x = NORTH) [x, 6.5]], [[67.3, 6.5], [71.3, 2.9], [71.35, -2.2], [67.4, -5.9]], [for (i = [4:-1:0]) [SOUTH[i], -6.05]]);
  for (i = [0:len(TURRETS) - 1]) let (t = TURRETS[i], f = feet[i], d = unit(t - f), far = norm(t - f)) {
    translate([f[0], f[1], 0]) {
      material(PALE) { rotate(22.5) translate([0, 0, 11]) cylinder(h = 14.6, r = 0.48, $fn = 8); translate([0, 0, 25.5]) cylinder(h = TIPS - 25.5, r1 = 0.42, r2 = 0.03, $fn = 6); }
      material(TRIM) for (z = [26.1, 26.9, 27.6], a = [0:120:240]) rotate(a) translate([0.42 * (TIPS - z) / 3.1, 0, z]) sphere(0.12, $fn = 4);
      rotate(atan2(d[1], d[0])) material(TRIM) translate([0, 0.2, 0]) rotate([90, 0, 0]) linear_extrude(0.4) difference() {
        polygon(concat([[far - 0.8, 15.6], [0.2, 20.6]], [for (k = [0:7]) let (s = k / 7) [0.2 + (far - 1) * s, 19.3 - 7 * (1 - sqrt(1 - s * s)) * 0.96]]));
        for (k = [[0.16, 0.42], [0.36, 0.48], [0.56, 0.44]]) translate([0.2 + (far - 1) * k[0], 20.6 - 5 * k[0] - 0.95]) circle(k[1] * 0.85, $fn = 8);
      }
    }
  }
}

low();
high();
for (t = TURRETS) turret(t);
props();
