// The Great Cloister of Westminster Abbey: four covered walks round a square lawn. Drawn on the same axes as the nave: x runs
// east, y north, and zero is the middle of the Abbey's crossing, 4.7 m above the sea. The lawn is 0.6 m below that.
use <openheritage-1.scad>

WALL = "tawny-stone";
NEW = "weathered-stone";
DEEP = -1.6;
LAWN = [[-47.3, -49.8], [-13.3, -17.5]];   // its south-west and north-east corners, from OpenStreetMap

// A row of wide windows with open tracery, each between two buttresses, in `stand()`
module arcade(long, count, top, rail) {
  w = long / count;
  material(WALL) difference() {
    translate([0, 0, DEEP]) cube([long, 0.8, rail - DEEP]);
    for (i = [0:count - 1]) translate([(i + 0.5) * w, 2, 0.35]) rotate([90, 0, 0]) linear_extrude(4) arch("pointed", w - 1.5, 4.35, rise = 2.6);
  }
  for (i = [0:count - 1]) translate([(i + 0.5) * w, 0.45, 0.35]) let (span = w - 1.5) material(WALL) slab(0.14) difference() {
    arch("pointed", span + 0.02, 4.36, rise = 2.6);
    for (k = [0:3]) translate([(k - 1.5) * span / 4, -0.01]) arch("pointed", span / 4 - 0.14, 2.2);
    for (p = [[-0.24, 2.55], [0.24, 2.55], [0, 3.35]]) translate([p[0] * span, p[1]]) for (q = [0:3]) rotate(q * 90) translate([0.22, 0]) circle(0.24, $fn = 6);
  }
  material(WALL) {
    box([0, -0.18, top - 0.3], [long, 0.02, top - 0.05]); box([0, -0.12, rail - 0.12], [long, 0.85, rail + 0.06]);
    for (i = [0:count]) translate([min(max(i * w, 0.4), long - 0.4), 0, 0]) buttress(0.75, [[1, 2.6], [0.7, top - 0.7]], slope = 1.3, base = DEEP);
  }
}

// The walks are solid blocks with a dark space behind the windows
module walk(from, to, top, foot = DEEP) {
  material("lead") translate([from[0], from[1], top - 0.15]) cube([to[0] - from[0], to[1] - from[1], 0.15]);
  material(NEW) translate([from[0], from[1], foot]) cube([to[0] - from[0], to[1] - from[1], top - 0.15 - foot]);
}

x0 = LAWN[0][0]; x1 = LAWN[1][0]; y0 = LAWN[0][1]; y1 = LAWN[1][1];

// the back of each walk is an outer wall, and the passage in front of it is paved and open to the lawn
module passage(from, to, top) {
  material("lead") translate([from[0], from[1], top - 0.25]) cube([to[0] - from[0], to[1] - from[1], 0.25]);
  material("paving") translate([from[0], from[1], DEEP]) cube([to[0] - from[0], to[1] - from[1], -0.3 - DEEP]);
}
passage([-53.5, -55.3], [x0 + 0.1, -13.4], 5.8);
passage([x0, -55.3], [x1 + 0.3, y0 + 0.1], 5.5);
passage([x1 - 0.1, -55.3], [-7, -17.4], 9.9);
passage([x0, y1 - 0.1], [x1 + 0.3, -13.2], 7.2);
material(NEW) {
  translate([-53.7, -56.3, DEEP]) cube([0.9, 42.8, 6.1 - DEEP]);
  translate([-53.7, -56.3, DEEP]) cube([47.2, 1, 9.2 - DEEP]);
  translate([-7.2, -55.5, DEEP]) cube([0.8, 23.5, 10 - DEEP]);
  // above the east walk the wall goes on up, with a row of small windows
  difference() { translate([x1, -55, 5.6]) cube([0.6, 37.4, 4.6]); for (i = [0:5]) translate([x1 - 1, y0 + 2.8 + i * 5.4, 7.2]) cube([3, 0.9, 1.3]); }
}
material("shadow") for (i = [0:5]) translate([x1 + 0.3, y0 + 2.7 + i * 5.4, 7.1]) cube([0.1, 1.1, 1.5]);

stand([x0, y0], [x0, y0 + 0.001 + (y1 - y0)]) arcade(y1 - y0, 6, 5.8, 6.1);      // west walk, seen from the lawn
stand([x1, y0], [x0, y0]) arcade(x1 - x0, 6, 5.5, 5.9);                          // south
stand([x1, y1], [x1, y0]) arcade(y1 - y0, 6, 5.5, 5.9);                          // east
stand([x0, y1], [x1, y1]) arcade(x1 - x0, 6, 7.2, 7.7);                          // north

// the small fountain in the middle
translate([-30.2, -33.6, -0.6]) {
  material("paving") cylinder(h = 0.12, r = 2.6, $fn = 16);
  material("weathered-lead") difference() { cylinder(h = 0.95, r = 1.25, $fn = 8); translate([0, 0, 0.7]) cylinder(h = 1, r = 1.12, $fn = 8); }
  material("still-water") cylinder(h = 0.8, r = 1.13, $fn = 8);
}
