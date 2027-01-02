// The Chapter House of Westminster Abbey and, beside it, the long low range with the Pyx Chamber. Drawn on the same axes as the
// nave: x runs east, y north, and zero is the middle of the Abbey's crossing, 4.7 m above the sea.
use <openheritage-1.scad>

WALL = "ashlar";
DRESS = "portland-stone";
LEAD = "lead";
DEEP = -1.6;

MIDDLE = [22.15, -40.25];   // from OpenStreetMap, as is the plan of the piers
WIDE = 9.7;                 // from the middle to each wall
EAVES = 19.4;               // from the laser survey, as is the tip
RAIL = 22;
TIP = 35.4;
CORNER = WIDE / cos(22.5);

// the piers that stand apart from the walls: [angle, where the far one begins, where it ends, its height]
PIERS = [[22.5, 15.8, 19.2, 12.4], [67.5, 16.2, 20, 12.6], [-22.5, 15.3, 18.7, 11.2], [-67.5, 16, 19.7, 10.6], [-112.5, 15.1, 18.5, 10.6]];

module body() {
  openings() {
    material(WALL) translate([0, 0, DEEP]) rotate(22.5) cylinder(h = EAVES - DEEP, r = CORNER, $fn = 8);
    for (a = [0, 45, 90, -45, -90]) rotate(a + 90) translate([0, -WIDE, 5.6]) tracery_window(6, 11.9, 4, "geometric", depth = 0.7, stone = DRESS, glass = "leaded-panes", sides = WALL, bar = 0.2, ring = DRESS, ring_width = 0.35);
    rotate(-45) translate([0, -WIDE, 5.6]) opening("pointed", 6, 11.9, depth = 0.5, fill = WALL, sides = WALL, ring = DRESS, ring_width = 0.35);
  }
  for (a = [0:45:315]) rotate(a) translate([0, -WIDE, 0]) {
    half = WIDE * tan(22.5);
    material(DRESS) {
      box([-half - 0.1, -0.35, EAVES - 0.5], [half + 0.1, 0.1, EAVES]);
      box([-half - 0.1, -0.3, 4.6], [half + 0.1, 0.05, 4.9]);
      box([-half - 0.15, -0.45, DEEP], [half + 0.15, 0.05, 1]);
      // the plain parapet
      box([-half, -0.1, EAVES - 0.1], [half, 0.4, RAIL - 0.5]);
      box([-half - 0.1, -0.28, EAVES + 0.9], [half + 0.1, 0.1, EAVES + 1.1]);
      box([-half - 0.1, -0.22, RAIL - 0.7], [half + 0.1, 0.5, RAIL - 0.45]);
    }
  }
  // a pinnacle at each corner
  for (a = [22.5:45:360]) rotate(a) translate([CORNER - 0.35, 0, 0]) {
    material(DRESS) { box([-0.6, -0.65, DEEP], [0.75, 0.65, EAVES + 1.5]); translate([0, 0, EAVES + 1.5]) rotate(45) cylinder(h = 4, r1 = 0.75, r2 = 0.05, $fn = 4); translate([0, 0, EAVES + 5.4]) sphere(0.18, $fn = 6); }
  }
  material(LEAD) {
    translate([0, 0, EAVES]) rotate(22.5) cylinder(h = TIP - EAVES, r1 = CORNER - 0.75, r2 = 0.12, $fn = 8);
    for (a = [0:45:315]) rotate(a) for (i = [-2:2]) let (x = i * 1.4) bar([WIDE - 0.75, x, EAVES + 0.05], [max(abs(x) / tan(22.5), 0.2), x, TIP - (TIP - EAVES) * max(abs(x) / tan(22.5), 0.2) / (WIDE - 0.75) + 0.05], 0.13);
    for (a = [22.5:45:360]) rotate(a) bar([CORNER - 0.75, 0, EAVES + 0.05], [0.1, 0, TIP + 0.02], 0.2);
    turned([[0.3, TIP - 0.5], [0.34, TIP], [0.14, TIP + 0.25], [0.24, TIP + 0.6], [0.05, TIP + 1], [0.04, TIP + 2.2]], 8);
  }
}

module piers() for (p = PIERS) rotate(p[0]) {
  material(DRESS) {
    translate([p[1], -0.75, DEEP]) cube([p[2] - p[1], 1.5, p[3] - 1.6 - DEEP]);
    translate([0, 0.75, 0]) rotate([90, 0, 0]) linear_extrude(1.5) polygon([[p[1], p[3] - 1.7], [p[2], p[3] - 1.7], [p[2], p[3] - 1.2], [p[1], p[3] + 0.3]]);
    translate([p[2] - 0.1, -0.85, DEEP]) cube([0.7, 1.7, 3.4 - DEEP]);
  }
  // a quarter of an arch to the wall
  material(WALL) translate([0, 0.55, 0]) rotate([90, 0, 0]) linear_extrude(1.1) polygon(concat([[p[1] + 0.1, p[3] - 0.4], [CORNER - 0.5, 15.6]], [for (i = [0:8]) let (s = i / 8) [CORNER - 0.5 + (p[1] + 0.6 - CORNER) * s, 4.6 + (13.9 - 4.6) * sqrt(1 - s * s)]]));
}

translate(MIDDLE) { body(); piers(); }

// the passage that leads to it, with its flat lead roof
material(WALL) { translate([4.5, -43.8, DEEP]) cube([9, 11.6, 9.6 - DEEP]); translate([4.4, -44.1, 9]) cube([8, 0.4, 1.4]); }
material(LEAD) translate([4.6, -43.7, 9.6]) cube([8.4, 11, 0.15]);

// the range over the Pyx Chamber and the undercroft, which was the monks' dormitory
openings() {
  material("weathered-stone") translate([-6.4, -55.6, DEEP]) cube([11.2, 21.4, 12.5 - DEEP]);
  for (y = [-47.5, -50.3, -53]) stand([4.8, y], [4.8, y + 1]) { translate([0, 0, 0.9]) opening("round", 0.9, 1.9, depth = 0.5, fill = "leaded-panes", sides = WALL); translate([0, 0, 8.6]) opening("pointed", 1.1, 2.3, depth = 0.3, fill = "leaded-panes", sides = WALL); }
  for (y = [-38, -42, -46, -50, -54]) stand([-6.4, y], [-6.4, y - 1]) translate([0, 0, 10.4]) opening("flat", 1.3, 1, depth = 0.2, fill = "leaded-panes", sides = WALL);
}
material("slate") translate([-0.8, -55.5, 0]) rotate([90, 0, 180]) linear_extrude(21.2) polygon([[-5.5, 12.45], [5.5, 12.45], [0, 13.5]]);
material(DRESS) { translate([-6.5, -55.7, 12.1]) cube([0.35, 21.5, 0.9]); translate([4.55, -55.7, 12.1]) cube([0.35, 21.5, 0.9]); }
