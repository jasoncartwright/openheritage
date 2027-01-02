// The two transepts of Westminster Abbey, whose fronts have the great rose windows. Drawn on the same axes as the nave.
// x runs east along the nave and y runs north. Zero is the middle of the crossing, 4.7 m above the sea.
use <openheritage-1.scad>

WALL = "weathered-stone";   // the older, yellower faces between the buttresses
DRESS = "portland-stone";          // buttresses, parapets and pinnacles, renewed in paler stone
CARVED = "pale-golden-stone"; // the north portals, cleaned and golden
LEAD = "lead";
DEEP = -1.6;                // how far the walls go below the ground

// Heights, from the laser survey
AISLE = 21.4;  // flat lead roof over the aisles and the gallery above them
LOW = 22.5;    // top of the parapet there
EAVES = 32;    // where the lead of the high roofs begins
HIGH = 34;     // top of the battlements beside it
RIDGE = 42.3;
HALF = 6.4;    // half the width of the tall middle of the church

function mid(list) = [for (i = [0:len(list) - 2]) (list[i] + list[i + 1]) / 2];
function size(a, b) = norm(b - a);

// ---- windows

module low_window() translate([0, 0, 3.1]) tracery_window(3.4, 9.8, 2, "geometric", depth = 0.55, stone = DRESS, sides = WALL, bar = 0.16, ring = WALL, ring_width = 0.3);
module gallery_window() translate([0, 0, 14.7]) { opening("pointed", 3.7, 3.9, rise = 2.9, depth = 0.5, fill = "leaded-panes", sides = WALL, ring = DRESS, ring_width = 0.25); }
// three circles in each, with six lobes
module gallery_tracery() material(DRESS) translate([0, 0.48, 14.7]) slab(0.06, 0.16) difference() {
  arch("pointed", 3.72, 3.92, rise = 2.9);
  for (p = [[-0.82, 0.92], [0.82, 0.92], [0, 2.35]]) translate(p) for (i = [0:5]) rotate(i * 60) translate([0.42, 0]) circle(0.28, $fn = 6);
}
module high_window() translate([0, 0, 23.6]) tracery_window(3.3, 7.8, 2, "geometric", depth = 0.5, stone = DRESS, sides = DRESS, bar = 0.16);

// ---- stonework

module figure(height) material("carved-stone") {
  turned([[0.2, 0], [0.24, 0.1], [0.19, height * 0.5], [0.23, height * 0.78], [0.08, height * 0.85]], 7);
  translate([0, 0, height * 0.91]) sphere(height * 0.085, $fn = 7);
}

module spirelet(width, from, top) material(DRESS) translate([0, 0, from]) {
  for (i = [0:3]) rotate(i * 90) translate([0, -width * 0.5, 0]) rotate([90, 0, 0]) translate([0, 0, -0.1]) linear_extrude(0.16) polygon([[-width * 0.5, -0.05], [width * 0.5, -0.05], [0, width * 0.85]]);
  rotate(45) cylinder(h = top - from, r1 = width * 0.64, r2 = 0.05, $fn = 4);
  translate([0, 0, (top - from) * 0.96]) sphere(0.17, $fn = 6);
}

// A little house for a statue, standing out from a pier, its gable at the top
module niche(width, out, from, to) {
  material(DRESS) difference() {
    translate([0, 0.02, 0]) rotate([90, 0, 0]) linear_extrude(out) polygon([[-width / 2, from], [width / 2, from], [width / 2, to - width * 1.1], [0, to], [-width / 2, to - width * 1.1]]);
    translate([0, -out + 0.45, from + 0.5]) rotate([90, 0, 0]) linear_extrude(2) arch("pointed", width * 0.62, to - from - width * 0.9);
  }
  translate([0, -out + 0.22, from + 0.5]) figure(2);
}

// The great buttresses of the nave, outside an aisle wall, in `stand()` on that wall
module great_pier(width = 1.5, tip = 34.4) {
  material(DRESS) {
    buttress(width + 0.25, [[3.2, 1.3]], slope = 0.5, base = DEEP);
    buttress(width, [[2.55, 17.4], [1.9, 21]], slope = 1.3, base = DEEP);
    translate([-width / 2, -1.1, 18]) cube([width, 1.9, 10.4]);
  }
  translate([0, -1, 0]) niche(width, 0.75, 21.4, 27.6);
  translate([0, -0.15, 0]) spirelet(width, 28.4, tip);
}

// A flying buttress: `from` and `to` are [distance, height] of its upper edge
module flyer(from, to, width = 0.6) material(DRESS) rotate([90, 0, 0]) translate([0, 0, -width / 2]) linear_extrude(width)
  polygon(concat([to, from], [for (i = [0:8]) let (s = i / 8) [from[0] + (to[0] - from[0]) * s, from[1] - 3.4 + (to[1] - from[1] + 1.9) * sqrt(1 - (1 - s) * (1 - s))]]));

// Both of the flyers over an aisle, along x, from a pier at `far` to the high wall at `near`
module flyers(far, near) {
  flyer([far, 25.8], [near, 29.4]);
  flyer([far, 21.7], [near, 25]);
}

module pitched(half, from, to) material(LEAD) {
  rotate([90, 0, 90]) translate([0, 0, from]) linear_extrude(to - from) polygon([[-half, EAVES], [half, EAVES], [0, RIDGE]]);
  // rolls in the lead
  for (x = [from + 1.2:1.45:to - 0.4], s = [-1, 1]) bar([x, s * (half - 0.5), EAVES + 0.88], [x, 0, RIDGE + 0.04], 0.14);
}

// The tall middle of an arm, along x
module vessel(from, to, half = HALF) {
  material(DRESS) translate([from, -half, AISLE - 1]) cube([to - from, 2 * half, EAVES - AISLE + 1]);
  pitched(half - 0.1, from, to);
}

module high_parapet(from, to) material(DRESS) {
  stand(from, to) box([0, -0.18, 31.2], [size(from, to), 0.02, 31.6]);
  battlements([from, to], 0.45, EAVES - 0.4, 33.3, HIGH, merlon = 1.1, gap = 0.75, cap = 0.1);
}

module low_parapet(from, to) material(DRESS) {
  stand(from, to) { box([0, -0.2, AISLE - 0.5], [size(from, to), 0.02, AISLE - 0.1]); box([0, 0, AISLE - 0.3], [size(from, to), 0.45, LOW]); }
  stand(from, to) box([0, -0.25, 2.3], [size(from, to), 0.02, 2.6]);
  stand(from, to) box([0, -0.3, DEEP], [size(from, to), 0.02, 0.9]);
}

// ---- the transepts

module side_pier() {
  material(DRESS) { buttress(1.35, [[2.5, 16], [1.5, 21.5]], slope = 1.3, base = DEEP); translate([-0.65, -0.4, 18]) cube([1.3, 1.5, 10]); }
  translate([0, 0.2, 0]) spirelet(1.3, 28, 33.6);
}

// One transept, drawn as the north one, with its front at `front`. `side` is the sign of the east in this drawing.
module transept(front, side, portals) {
  ends = [18.05, 24.05];
  rows = [15.6, 21.05, 27.2];
  openings() {
    material(WALL) translate([-13.5, 5, DEEP]) cube([27.9, front - 6.5, AISLE - DEEP]);
    for (y = rows) {
      if (side > 0 || y > 16) stand([-13.5, y], [-13.5, y - 1]) { if (portals) low_window(); gallery_window(); }
      if (y > 20 && side > 0) stand([14.4, y], [14.4, y + 1]) { low_window(); gallery_window(); }
    }
  }
  for (y = rows) {
    if (side > 0 || y > 16) stand([-13.5, y], [-13.5, y - 1]) gallery_tracery();
    if (y > 20 && side > 0) stand([14.4, y], [14.4, y + 1]) gallery_tracery();
  }
  material(LEAD) translate([-13.2, 5, AISLE - 0.1]) cube([27.3, front - 5.4, 0.2]);
  low_parapet([-13.5, front], [-13.5, 13]);
  low_parapet([14.4, 18.5], [14.4, front]);
  openings() {
    rotate(90) vessel(6.9, front - 1.5);
    for (y = mid([6.4, 12.2, 18.05, 24.05, 30]), s = [-1, 1]) stand([s * HALF, y], [s * HALF, y + s]) high_window();
  }
  high_parapet([-HALF, front - 1], [-HALF, 6.6]);
  high_parapet([HALF, 6.6], [HALF, front - 1]);
  for (y = ends) {
    stand([-13.5, y], [-13.5, y - 1]) side_pier();
    stand([14.4, y], [14.4, y + 1]) side_pier();
    translate([0, y, 0]) { flyers(13.9, HALF - 0.1); rotate(180) flyers(13, HALF - 0.1); }
  }
  // the first pier, over the corner with the aisles
  for (x = [-12.7, 13.3]) translate([x, 12.3, 0]) {
    material(DRESS) translate([-0.75, -0.75, 20]) cube([1.5, 1.5, 8.6]);
    spirelet(1.5, 28.6, 34);
  }
  translate([0, 12.3, 0]) { flyers(13, HALF - 0.1); rotate(180) flyers(12.5, HALF - 0.1); }
}

// A wheel of glass. Each petal runs from the small wheel in the middle to a ring of circles.
module rose(radius) {
  material("leaded-panes") translate([0, 0.42, 0]) rotate([90, 0, 0]) cylinder(h = 0.05, r = radius, $fn = 48);
  material(DRESS) slab(0.4, -0.05) difference() {
    circle(radius + 0.05, $fn = 48);
    circle(radius * 0.13, $fn = 10);
    for (i = [0:7]) rotate(i * 45) translate([radius * 0.27, 0]) circle(radius * 0.085, $fn = 8);
    for (i = [0:15]) rotate(i * 22.5) {
      polygon([[radius * 0.42, -radius * 0.06], [radius * 0.7, -radius * 0.115], [radius * 0.76, -radius * 0.075], [radius * 0.78, 0], [radius * 0.76, radius * 0.075], [radius * 0.7, radius * 0.115], [radius * 0.42, radius * 0.06], [radius * 0.38, 0]]);
      rotate(11.25) translate([radius * 0.875, 0]) circle(radius * 0.095, $fn = 8);
    }
  }
}

// A tall turret with eight sides and a spire, from a square pier
module turret(radius, from, top, tip) {
  material(DRESS) {
    translate([0, 0, from]) rotate(22.5) cylinder(h = top - from, r = radius, $fn = 8);
    for (i = [0:7]) rotate(i * 45) translate([radius * 0.85, 0, top - 2.6]) rotate([90, 0, 90]) linear_extrude(0.25) polygon([[-0.36, 0], [0.36, 0], [0.36, 2], [0, 2.9], [-0.36, 2]]);
    translate([0, 0, top]) rotate(22.5) cylinder(h = 0.3, r = radius * 1.15, $fn = 8);
  }
  material("stained-grey-stone") translate([0, 0, top + 0.3]) rotate(22.5) cylinder(h = tip - top - 0.3, r1 = radius * 1.08, r2 = 0.05, $fn = 8);
  material(DRESS) translate([0, 0, tip]) sphere(0.2, $fn = 6);
}

// A deep doorway under a gable, in `stand()`: each order of its arch is smaller and further back
module portal(width, height, peak, out, doors) {
  gable = width / 2 + 0.75;
  material(CARVED) difference() {
    translate([0, 0.2, 0]) rotate([90, 0, 0]) linear_extrude(out + 0.2) polygon([[-gable, DEEP], [gable, DEEP], [gable, height * 0.66], [0, height + 0.9], [-gable, height * 0.66]]);
    for (i = [0:4]) let (w = width - i * width * 0.1) translate([0, -out + 0.35 + i * 0.5, 0]) rotate([90, 0, 0]) linear_extrude(out + 1) union() { arch("pointed", w, height - i * width * 0.06); translate([-w / 2, -2]) square([w, 3]); }
  }
  material(DRESS) translate([0, -out + 0.35, 0]) rotate([90, 0, 0]) linear_extrude(0.5) difference() {
    polygon([[-gable - 0.25, height * 0.62], [0, peak], [gable + 0.25, height * 0.62]]);
    arch("pointed", width, height);
    translate([0, height + (peak - height) * 0.36]) _foil(width * 0.09);
  }
  material(DRESS) translate([0, -out + 0.1, peak - 0.2]) { box([-0.12, -0.12, 0], [0.12, 0.12, 1.3]); box([-0.4, -0.1, 0.6], [0.4, 0.1, 0.85]); }
  // doors, and the carved field above them
  inner = width * 0.6;
  translate([0, -out + 2.3, 0]) {
    material(CARVED) slab(0.3) difference() { arch("pointed", inner + 0.2, height - width * 0.24); translate([-inner / 2 + 0.05, -1]) square([inner - 0.1, height * 0.42 + 1]); }
    for (i = [0:doors - 1]) let (w = inner / doors) translate([-inner / 2 + w * (i + 0.5), 0, 0]) {
      material("dark-timber") slab(0.2, -0.05) translate([-w / 2 + 0.08, DEEP]) square([w - 0.16, height * 0.42 - DEEP]);
      material("black-iron") for (z = [1, 2.6]) if (z < height * 0.4) slab(0.02, -0.01) translate([-w / 2 + 0.15, z]) square([w - 0.3, 0.08]);
    }
    if (doors > 1) { material(CARVED) box([-0.15, -0.3, DEEP], [0.15, 0.2, height * 0.42]); translate([0, -0.45, height * 0.2]) figure(1.7); }
    // bands of small figures
    material("carved-stone") for (z = [0.48, 0.6, 0.72], x = [-3:3]) if (abs(x) < 4 - 9 * (z - 0.42)) translate([x * inner * 0.13, -0.04, height * z]) cylinder(h = height * 0.085, r1 = width * 0.03, r2 = width * 0.016, $fn = 5);
  }
}
module _foil(r) { for (i = [0:3]) rotate(i * 90) translate([r * 0.62, 0]) circle(r * 0.62, $fn = 8); circle(r * 0.6, $fn = 8); }

module arcade(width, count, from, height) {
  w = width / count;
  for (i = [0:count - 1]) translate([-width / 2 + w * (i + 0.5), 0, from]) opening("pointed", w - 0.32, height, depth = 0.6, fill = "shadow", sides = DRESS);
}

// The whole front of a transept, in `stand()` on its wall. `out` is how far its porches come.
module front(portals) {
  openings() {
    material(WALL) { translate([-13.4, 0, DEEP]) cube([26.8, 1.4, AISLE - DEEP]); translate([-6.4, 0, AISLE - 1]) cube([12.8, 1.4, 34 - AISLE]); }
    for (x = [-3.55, -1.35, 1.35, 3.55]) translate([x, 0, 10.2]) opening("pointed", 1.15, 5.6, depth = 0.7, fill = "leaded-panes", sides = WALL, ring = DRESS, ring_width = 0.22);
    for (s = [-1, 1]) translate([s * 9.6, 0, 10]) opening("pointed", 1.5, 5.4, depth = 0.7, fill = "leaded-panes", sides = WALL, ring = DRESS, ring_width = 0.25);
    translate([0, 0, 17.8]) arcade(9, 6, 0, 3.3);
    for (s = [-1, 1]) translate([s * 9.6, 0, 17.8]) arcade(5, 4, 0, 3.1);
    translate([0, 0, 22.4]) opening("circle", 10.4, 10.4, depth = 0.9, sides = CARVED);
  }
  translate([0, 0.3, 27.6]) rose(5.2);
  // the corners round the rose
  material(CARVED) for (x = [-1, 1], z = [-1, 1]) translate([x * 4.3, 0, 27.6 + z * 4.3]) slab(0.02, 0.1) difference() { circle(0.85, $fn = 12); circle(0.55, $fn = 10); }
  material(DRESS) {
    for (z = [17, 21.5, 33.1]) box([-5, -0.28, z], [5, 0.02, z + 0.4]);
    for (z = [17, 21.3], s = [-1, 1]) box([s * 9.6 - 3, -0.28, z], [s * 9.6 + 3, 0.02, z + 0.4]);
    // arches over pairs of windows
    for (x = [-2.45, 2.45]) translate([x, 0, 10]) slab(0.02, 0.22) difference() { arch("pointed", 4.6, 7.0); arch("pointed", 4, 6.6); }
    for (x = [-9.6, 9.6]) translate([x, 0, 10]) slab(0.02, 0.22) difference() { arch("pointed", 5, 7.0); arch("pointed", 4.4, 6.6); }
    // the gable, with its blind tracery
    translate([0, 0, 33.4]) slab(0.9) difference() {
      polygon([[-5.4, 0], [5.4, 0], [0, 11.2]]);
      for (p = [[-2.1, 1.8], [2.1, 1.8], [0, 4.4]]) translate(p) _foil(1.1);
      for (p = [[0, 1.3], [0, 7.2]]) translate(p) _foil(0.6);
    }
    for (s = [-1, 1]) bar([s * 5.5, 0.3, 33.3], [0, 0.3, 44.7], 0.5);
    translate([0, 0.3, 44.5]) { box([-0.12, -0.12, 0], [0.12, 0.12, 1.8]); box([-0.55, -0.1, 0.9], [0.55, 0.1, 1.15]); }
  }
  material(WALL) translate([0, 0, 33.4]) slab(0.95, -0.35) polygon([[-5.2, 0.1], [5.2, 0.1], [0, 10.8]]);
  // four piers that end in turrets
  for (s = [-1, 1]) {
    translate([s * 5.75, 0, 0]) {
      material(DRESS) { buttress(1.9, [[3.6, 11], [2.6, 21.5], [1.6, 30]], slope = 1.2, base = DEEP); translate([-0.95, -0.9, 20]) cube([1.9, 2, 14]); }
      translate([0, -2.1, 0]) niche(1.5, 0.75, 17, 23.5);
      translate([0, -1.2, 0]) niche(1.5, 0.65, 26, 33.5);
      translate([0, 0.1, 0]) turret(1.05, 34, 40.2, 49.6);
    }
    translate([s * 13.4, 0, 0]) {
      material(DRESS) { buttress(2.1, [[3.6, 11], [2.4, 21.5]], slope = 1.2, base = DEEP); translate([-1.05, -0.9, 18]) cube([2.1, 2.2, 9]); }
      translate([0, -2, 0]) niche(1.5, 0.7, 17, 23.5);
      translate([0, -0.8, 0]) niche(1.4, 0.5, 24, 29.5);
      translate([0, 0.1, 0]) turret(1.3, 26, 33.8, 41);
    }
    // the sloping arches between them
    if (s > 0) translate([0, 0.4, 0]) { flyer([12.6, 29.4], [6.5, 32.8], 0.8); flyer([12.6, 24], [6.5, 27.6], 0.7); }
    else translate([0, 0.4, 0]) rotate(180) { flyer([12.6, 29.4], [6.5, 32.8], 0.8); flyer([12.6, 24], [6.5, 27.6], 0.7); }
    if (portals) translate([s * 9.6, 0, 0]) portal(4.3, 7.6, 10.6, 3.8, 1);
  }
  if (portals) portal(7.9, 11, 16.6, 3.9, 2);
}

transept(31.3, 1, true);
stand([0.4, 31.3], [-1, 31.3]) front(true);
mirror([0, 1, 0]) transept(31.6, -1, false);
stand([0.4, -31.6], [1, -31.6]) front(false);
