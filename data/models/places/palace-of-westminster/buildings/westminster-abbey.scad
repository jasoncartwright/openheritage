// The nave, the choir and the east end of Westminster Abbey. Its west towers, transepts, Lady Chapel, cloisters and Chapter
// House have files of their own, drawn on the same axes.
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

// Plan, from OpenStreetMap and the laser survey
NORTH = 12.85; // outer faces of the nave's aisles
SOUTH = -13.3;
WEST = -69.4;  // the back of the west towers
NORTH_PIERS = [-64.8, -58.9, -53.25, -47.05, -41.35, -35.6, -29.75, -24.1, -18.4];
SOUTH_PIERS = [-64.6, -58.7, -53.2, -47.2, -41.3, -35.5, -29.75, -23.9, -18.1];
APSE = [[25, HALF], [29.3, 5.4], [31.9, 2.4], [31.9, -2.4], [29.3, -5.4], [25, -HALF]];
// the ring of chapels round the east end, its corners from north to south
RING = [[14.3, 18.8], [21.3, 18.9], [25.8, 20.7], [30.4, 18.9], [32.3, 15.4], [35.9, 16.6], [40.3, 14.8], [42, 10.5], [43.8, 6],
        [43.8, -6], [42, -10.8], [40.3, -14.9], [35.9, -16.6], [32.2, -15.6], [30.3, -19.2], [26, -21], [21.3, -19.1], [14.3, -19]];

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

// ---- the nave

module nave() {
  north = concat([WEST + 1.5], NORTH_PIERS, [-13.6]);
  south = concat([WEST], SOUTH_PIERS, [-13.2]);
  openings() {
    material(WALL) translate([WEST - 0.5, SOUTH, DEEP]) cube([-WEST - 5, NORTH - SOUTH, AISLE - DEEP]);
    for (x = mid(north)) stand([x, NORTH], [x - 1, NORTH]) { low_window(); gallery_window(); }
    // the cloister covers the foot of the south windows
    for (x = mid(south)) stand([x, SOUTH], [x + 1, SOUTH]) {
      translate([0, 0, 8.3]) tracery_window(3.4, 5, 2, "geometric", depth = 0.55, stone = DRESS, sides = WALL, bar = 0.16);
      gallery_window();
    }
  }
  for (x = mid(north)) stand([x, NORTH], [x - 1, NORTH]) gallery_tracery();
  for (x = mid(south)) stand([x, SOUTH], [x + 1, SOUTH]) gallery_tracery();
  material(LEAD) translate([WEST, SOUTH + 0.3, AISLE - 0.1]) cube([-WEST - 6, NORTH - SOUTH - 0.6, 0.2]);
  low_parapet([-13.4, NORTH], [WEST, NORTH]);
  low_parapet([WEST, SOUTH], [-13.4, SOUTH]);
  openings() {
    union() vessel(-79.2, -5);
    for (x = mid(concat([-69.4], NORTH_PIERS, [-12.5, -6.4]))) stand([x, HALF], [x - 1, HALF]) high_window();
    for (x = mid(concat([-69.4], SOUTH_PIERS, [-12.5, -6.4]))) stand([x, -HALF], [x + 1, -HALF]) high_window();
  }
  high_parapet([-6.6, HALF], [-70, HALF]);
  high_parapet([-70, -HALF], [-6.6, -HALF]);
  for (x = NORTH_PIERS) {
    stand([x, NORTH], [x - 1, NORTH]) great_pier();
    translate([x, 0, 0]) rotate(90) flyers(NORTH + 0.2, HALF - 0.1);
  }
  for (x = SOUTH_PIERS) {
    stand([x, SOUTH], [x + 1, SOUTH]) {
      material(DRESS) { translate([-0.75, -0.6, 7]) cube([1.5, 1.6, 21]); translate([-0.7, -0.5, DEEP]) cube([1.4, 1, 12]); }
      translate([0, 0.2, 0]) spirelet(1.5, 28, 34);
      // the outer piers stand beyond the cloister's north walk, and a second flight of arches crosses it
      if (x > -50) {
        material(DRESS) {
          translate([-0.72, -8.4, DEEP]) cube([1.44, 3, 17]);
          translate([-0.72, -7.4, 10]) cube([1.44, 2, 10.5]);
          translate([0, -5.4, 20.5]) rotate([90, 0, 0]) linear_extrude(2) polygon([[-0.72, 0], [0.72, 0], [0, 1.1]]);
          translate([0, -7.4, 15.4]) rotate([90, 0, 0]) linear_extrude(1) polygon([[-0.72, 0], [0.72, 0], [0, 1]]);
        }
        rotate(-90) { flyer([5.5, 19.6], [0.3, 24.8]); flyer([5.5, 13.6], [0.1, 17.4]); }
      } else material(DRESS) buttress(1.45, [[3.8, 12], [2.6, 19.5]], slope = 1.3, base = DEEP);
    }
    translate([x, 0, 0]) rotate(-90) flyers(-SOUTH, HALF - 0.1);
  }
}

// ---- the east end

module ring() {
  faces = [for (i = [0:len(RING) - 2]) [RING[i + 1], RING[i]]];
  openings() {
    material(WALL) translate([0, 0, DEEP]) linear_extrude(AISLE - DEEP) polygon(concat([[6, 12]], RING, [[6, -12]]));
    for (i = [0:len(faces) - 1]) if (i != 8 && size(faces[i][0], faces[i][1]) > 3.3) let (a = faces[i][0], b = faces[i][1], m = (a + b) / 2)
      stand(m, m + (b - a)) { low_window(); gallery_window(); }
  }
  for (i = [0:len(faces) - 1]) if (i != 8 && size(faces[i][0], faces[i][1]) > 3.3) let (a = faces[i][0], b = faces[i][1], m = (a + b) / 2)
    stand(m, m + (b - a)) gallery_tracery();
  material(LEAD) translate([0, 0, AISLE - 0.1]) linear_extrude(0.2) offset(-0.4) polygon(concat([[6, 12]], RING, [[6, -12]]));
  material(DRESS) {
    for (f = faces) { low_parapet(f[0], f[1]); }
    // slim buttresses at the corners of the chapels
    for (i = [1:len(RING) - 2]) if (abs(RING[i][1]) > 7) let (p = RING[i], c = [30, 0], d = (p - c) / norm(p - c))
      translate([p[0] - d[0] * 0.5, p[1] - d[1] * 0.5, 0]) rotate(atan2(d[1], d[0]) + 90) { buttress(1.3, [[2, 12], [1.35, 20.5]], slope = 1.4, base = DEEP); translate([0, -0.3, 20]) pinnacle(1, 4); }
  }
}

module choir() {
  ring();
  shape = concat([[5, HALF]], APSE, [[5, -HALF]]);
  openings() {
    material(DRESS) translate([0, 0, AISLE - 1]) linear_extrude(EAVES - AISLE + 1) polygon(shape);
    for (x = [9.9, 15.75, 20.6], s = [-1, 1]) stand([x, s * HALF], [x - s, s * HALF]) high_window();
    for (i = [0:len(APSE) - 2]) let (a = APSE[i + 1], b = APSE[i], m = (a + b) / 2) stand(m, m + (b - a)) translate([0, 0, 23.6]) tracery_window(2.4, 7.4, 2, "geometric", depth = 0.5, stone = DRESS, sides = DRESS, bar = 0.15);
  }
  pitched(HALF - 0.1, 5, 24.9);
  material(LEAD) hull() {
    translate([24.8, -HALF + 0.1, EAVES]) cube([0.1, 2 * HALF - 0.2, 0.01]);
    translate([24.8, 0, RIDGE - 0.02]) cube([0.9, 0.01, 0.02]);
    translate([0, 0, EAVES]) linear_extrude(0.01) polygon([for (p = APSE) p * 0.995]);
  }
  high_parapet([25, HALF], [6.6, HALF]);
  high_parapet([6.6, -HALF], [25, -HALF]);
  for (i = [0:len(APSE) - 2]) high_parapet(APSE[i + 1], APSE[i]);
  // the piers that stand up through the lead, and their flyers, each [pier, where it meets the high wall]
  for (s = [-1, 1], f = [[[18.3, 12.4], [18.3, HALF]], [[21, 12.4], [23.2, HALF]], [[30.3, 11.3], [28.8, 5.5]], [[36.9, 4.9], [31.5, 2.7]]])
    let (a = [f[0][0], s * f[0][1]], b = [f[1][0], s * f[1][1]], far = norm(a - b)) {
      translate([a[0], a[1], 0]) rotate(atan2((a - b)[1], (a - b)[0])) { material(DRESS) translate([-0.7, -0.7, 20]) cube([1.4, 1.4, 8]); spirelet(1.4, 28, 33); }
      translate([b[0], b[1], 0]) rotate(atan2((a - b)[1], (a - b)[0])) flyers(far - 0.3, -0.2);
    }
}

// ---- the low tower over the crossing

module lantern() {
  openings() {
    material(DRESS) translate([-7, -7, 30]) cube([14, 14, 14]);
    for (a = [0:90:270]) rotate(a) for (x = [-3, 3]) translate([x, -7, 37.5]) opening("round", 1.5, 4.2, depth = 0.4, fill = "leaded-panes", ring = DRESS, ring_width = 0.2);
  }
  material(DRESS) { translate([-7.25, -7.25, 43.9]) cube([14.5, 14.5, 0.5]); translate([-7.2, -7.2, 36.6]) cube([14.4, 14.4, 0.3]); }
  material(LEAD) {
    translate([-7.1, -7.1, 44.4]) cube([14.2, 14.2, 0.1]);
    translate([0, 0, 44.4]) rotate(45) cylinder(h = 4.9, r1 = 7.1 * sqrt(2), r2 = 0.05, $fn = 4);
    for (a = [0:90:270]) rotate(a) for (x = [-5:1.25:5]) bar([x, -6.9, 44.55], [x, -abs(x), 49.3 - abs(x) * 0.69], 0.12);
  }
}

nave();
choir();
lantern();
