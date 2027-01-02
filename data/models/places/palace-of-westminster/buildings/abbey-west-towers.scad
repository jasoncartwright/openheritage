// The west front of Westminster Abbey with its two towers, drawn on the same axes as the nave: x runs east along it, y north,
// and zero is the middle of the crossing, 4.7 m above the sea.
use <openheritage-1.scad>

WALL = "portland-stone";
TRIM = "ashlar";
PORCH = "weathered-stone";
GLASS = "leaded-panes";
DEEP = -1.6;

// From the laser survey: the cornice where the older work ends, each stage above it, and the tips
CORNICE = 35.3;
BELFRY = 44.6;
CROWN = 57.6;
ROOF = 58.7;
TOP = 60.3;
TIPS = 68.2;

AXIS = -0.3;          // the middle of the front
TOWERS = [9.8, -10.4]; // the middle of each tower, along y
MIDDLE = -75.9;       // and along x
HALF = 5;             // half the width of a tower above the cornice, without its corner strips
FRONT = -80.9;        // the wall between the buttresses

module figure(height) material("carved-stone") {
  turned([[0.2, 0], [0.25, 0.1], [0.19, height * 0.5], [0.24, height * 0.78], [0.08, height * 0.85]], 7);
  translate([0, 0, height * 0.91]) sphere(height * 0.085, $fn = 7);
}

// Upright panels cut shallow into a strip of wall, in rows, each with a pointed top and a little gable over it
module panelled(width, from, to, rows, count = 2) {
  high = (to - from) / rows;
  w = width / count;
  material(TRIM) for (r = [0:rows - 1], i = [0:count - 1]) translate([-width / 2 + w * (i + 0.5), 0, from + r * high + 0.15]) slab(0.01, 0.09) difference() {
    polygon([[-w / 2 + 0.05, 0], [w / 2 - 0.05, 0], [w / 2 - 0.05, high - 0.9], [0, high - 0.15], [-w / 2 + 0.05, high - 0.9]]);
    translate([0, 0.12]) arch("pointed", w - 0.38, high - 0.95);
  }
  material(WALL) for (r = [1:rows]) box([-width / 2 - 0.05, -0.16, from + r * high - 0.05], [width / 2 + 0.05, 0.02, from + r * high + 0.14]);
}

// ---- below the cornice

// A wide buttress with panels on its face
module front_buttress(width, out) {
  material(WALL) {
    translate([-width / 2 - 0.15, -out - 0.25, DEEP]) cube([width + 0.3, out + 1, 2.9 - DEEP]);
    translate([-width / 2, -out, DEEP]) cube([width, out + 1, CORNICE - DEEP]);
    for (z = [2.9, 11.2, 14.6, 24.5]) translate([-width / 2 - 0.1, -out - 0.14, z]) cube([width + 0.2, out + 0.5, 0.25]);
  }
  translate([0, -out, 0]) panelled(width - 0.3, 14.9, CORNICE - 1, 5, width > 3 ? 4 : 2);
}

// What is between two buttresses on a tower: a tall window, a blind circle and a louvred window
module tower_bay() {
  translate([0, 0, 3.6]) opening("pointed", 1.6, 8.2, depth = 0.9, fill = GLASS, sides = WALL, ring = TRIM, ring_width = 0.25);
  translate([0, 0, 25.4]) tracery_window(2.9, 6.4, 3, "perpendicular", depth = 0.7, stone = TRIM, glass = "louvres", sides = WALL, ring = TRIM, ring_width = 0.25, bar = 0.15);
}
module tower_bay_trim() material(TRIM) {
  translate([0, 0, 3.2]) slab(0.02, 0.25) difference() { arch("pointed", 4, 11.2); translate([0, -0.1]) arch("pointed", 3.4, 10.8); }
  translate([0, 0, 18.4]) slab(0.02, 0.18) difference() {
    arch("pointed", 3.7, 4.9);
    for (p = [[-0.72, 1], [0.72, 1], [-0.72, 2.3], [0.72, 2.3]]) translate(p) circle(0.55, $fn = 10);
    translate([0, 3.55]) circle(0.5, $fn = 10);
  }
  for (z = [2.7, 14.6, 17.6, 24.5]) box([-2.1, -0.2, z], [2.1, 0.02, z + 0.25]);
}

module lower_tower(s) {   // s is 1 for the north tower
  wall = s > 0 ? 14.8 : -15.4;      // the outer side
  inner = s > 0 ? 4.4 : -5;
  ys = [min(wall, inner), max(wall, inner)];
  bay = s > 0 ? 9.7 : -10.5;
  openings() {
    material(WALL) translate([FRONT, ys[0], DEEP]) cube([-69.5 - FRONT, ys[1] - ys[0], CORNICE - DEEP]);
    stand([FRONT, bay], [FRONT, bay - 1]) tower_bay();
    if (s > 0) stand([-75.8, wall], [-76.8, wall]) tower_bay();
    else stand([-75.6, wall], [-74.6, wall]) translate([0, 0, 25.4]) tracery_window(2.9, 6.4, 3, "perpendicular", depth = 0.7, stone = TRIM, glass = "louvres", sides = WALL, ring = TRIM, ring_width = 0.25, bar = 0.15);
  }
  stand([FRONT, bay], [FRONT, bay - 1]) tower_bay_trim();
  stand([-75.8, wall], [-75.8 - s, wall]) tower_bay_trim();
  // west, the corner and the one beside the middle; then the side
  stand([FRONT, s > 0 ? 13.9 : -14.6], [FRONT, -99]) front_buttress(4.2, 1.15);
  stand([FRONT, s > 0 ? 6.9 : -7.7], [FRONT, -99]) front_buttress(1.6, 1.2);
  for (x = [-79.9, -71.6]) stand([x, wall], [x - s, wall]) front_buttress(x < -75 ? 4.3 : 4.2, 1.25);
}

// ---- above it

module round_light() {
  translate([0, 0, 2.2]) round_window(3.1, bars = "petals", count = 8, depth = 0.5, frame = TRIM, glass = "shadow", sides = WALL, ring = TRIM, ring_width = 0.55, proud = 0.14);
}

// The black and gold dial, which has one hand
module dial() {
  translate([0, 0, 3.75]) {
    material("gilding") slab(0.05, 0.2) difference() { circle(2.15, $fn = 40); circle(2, $fn = 40); }
    material("black-iron") slab(0.05, 0.18) circle(2.02, $fn = 40);
    material("gilding") {
      slab(0.05, 0.24) difference() { circle(1.42, $fn = 36); circle(1.28, $fn = 36); }
      // the hours, as bars whose number is that of the strokes in each Roman figure
      for (h = [1:12]) let (n = [0, 1, 2, 3, 4, 2, 3, 4, 5, 3, 2, 3, 4][h]) rotate([0, h * 30, 0]) for (i = [0:n - 1]) translate([(i - (n - 1) / 2) * 0.13, 0, 1.52]) slab(0.05, 0.22) square([0.07, 0.38]);
    }
    material("pink-stone") slab(0.05, 0.22) for (i = [0:11]) rotate(i * 30) translate([0.22, -0.045]) square([0.9, 0.09]);
    clock_hands([4, 40]) {
      material("gilding") union() { clock_hand(1.3, 0.16, 0.9, 0.05, out = 0.3, thick = 0.04); translate([0, -0.3, 0]) rotate([90, 0, 0]) linear_extrude(0.04) translate([0, 1.05]) circle(0.16, $fn = 3); }
      material("gilding") translate([0, -0.28, 0]) rotate([90, 0, 0]) cylinder(h = 0.12, r = 0.2, $fn = 12);
    }
  }
}

// The curved hood over each circle, with its scrolls
module scrolls() material(TRIM) translate([0, 0, 6.5]) slab(0.02, 0.45) {
  difference() { translate([0, 0]) circle(1.9, $fn = 24); circle(1.45, $fn = 24); translate([-3, -3]) square([6, 3]); }
  for (s = [-1, 1]) translate([s * 1.9, 0.15]) circle(0.38, $fn = 10);
  polygon([[-0.5, 1.2], [0.5, 1.2], [0.7, 2.1], [0, 2.5], [-0.7, 2.1]]);
}

module upper_tower(at, clocks) translate([MIDDLE, at, 0]) {
  openings() {
    material(WALL) translate([-HALF, -HALF, CORNICE - 1]) cube([2 * HALF, 2 * HALF, CROWN - CORNICE + 1.1]);
    for (a = [0:90:270]) rotate(a) translate([0, -HALF, 0]) {
      if (!clocks[a / 90]) translate([0, 0, CORNICE + 0.6]) round_light();
      translate([0, 0, 46.1]) tracery_window(3, 9.2, 3, "perpendicular", depth = 0.7, stone = TRIM, glass = "louvres", sides = WALL, ring = TRIM, ring_width = 0.28, bar = 0.16, hood = true);
    }
  }
  for (a = [0:90:270]) rotate(a) translate([0, -HALF, 0]) {
    if (clocks[a / 90]) translate([0, 0, CORNICE + 0.6]) dial();
    translate([0, 0, CORNICE + 0.3]) scrolls();
    // strips up the corners, with a shallow panel in each stage
    for (s = [-1, 1]) translate([s * (HALF - 1), 0, 0]) {
      material(WALL) { box([-1.15, -0.45, CORNICE - 1], [1.15, 0.1, BELFRY]); box([-1.05, -0.35, BELFRY - 0.1], [1.05, 0.1, CROWN]); }
      material(TRIM) for (p = [[CORNICE + 1.2, 6.4, 0.45], [BELFRY + 1, 4.6, 0.35], [BELFRY + 7, 4.6, 0.35]]) translate([0, -p[2], p[0]]) slab(0.01, 0.07) difference() { translate([-0.75, 0]) square([1.5, p[1]]); translate([-0.55, 0.2]) square([1.1, p[1] - 0.4]); }
    }
    material(TRIM) {
      translate([0, -0.55, BELFRY - 0.4]) box([-HALF - 0.55, 0, 0], [HALF + 0.55, 0.7, 0.4]);
      translate([0, -0.4, BELFRY + 6.2]) for (s = [-1, 1]) box([s * 4 - 1.15, -0.05, 0], [s * 4 + 1.15, 0.5, 0.3]);
      translate([0, -0.6, CROWN - 0.1]) box([-HALF - 0.6, 0, 0], [HALF + 0.6, 0.8, 0.45]);
      // the pierced parapet
      for (i = [-3:3]) translate([i * 1.05, -0.3, CROWN + 0.3]) { box([-0.12, 0, 0], [0.12, 0.3, 1.9]); box([-0.34, 0, 1.7], [0.34, 0.3, i % 2 == 0 ? 2.75 : 2.3]); }
      box([-HALF, -0.3, CROWN + 1.5], [HALF, 0, CROWN + 1.85]);
    }
  }
  material("lead") translate([-HALF, -HALF, CROWN]) cube([2 * HALF, 2 * HALF, 0.9]);
  // pinnacles
  for (x = [-1, 1], y = [-1, 1]) translate([x * (HALF - 0.85), y * (HALF - 0.85), 0]) {
    material(WALL) { box([-1.05, -1.05, CROWN], [1.05, 1.05, TOP + 0.6]); translate([0, 0, TOP + 0.6]) rotate(22.5) cylinder(h = 1.5, r = 0.85, $fn = 8); }
    material(TRIM) {
      box([-1.15, -1.15, TOP + 0.35], [1.15, 1.15, TOP + 0.65]);
      for (a = [45:90:315]) rotate(a) translate([1.05, 0, TOP + 0.6]) cylinder(h = 2.2, r1 = 0.22, r2 = 0.03, $fn = 4);
      translate([0, 0, TOP + 2.1]) rotate(22.5) cylinder(h = TIPS - TOP - 2.1, r1 = 0.8, r2 = 0.06, $fn = 8);
      for (z = [0.2, 0.42, 0.64], a = [0:90:270]) let (r = 0.8 * (1 - z)) rotate(a) translate([r, 0, TOP + 2.1 + z * (TIPS - TOP - 2.1)]) sphere(0.16, $fn = 5);
      translate([0, 0, TIPS - 0.1]) sphere(0.22, $fn = 6);
    }
  }
}

// ---- the middle

module middle() {
  openings() {
    material(WALL) translate([FRONT, -5.2, DEEP]) cube([1.6, 9.8, CORNICE - 1.6 - DEEP]);
    stand([FRONT, AXIS], [FRONT, AXIS - 1]) translate([0, 0, 15.3]) tracery_window(7.6, 16.8, 7, "perpendicular", rise = 5.6, depth = 0.9, stone = TRIM, glass = GLASS, sides = WALL, ring = TRIM, ring_width = 0.35, bar = 0.17);
  }
  stand([FRONT, AXIS], [FRONT, AXIS - 1]) {
    // the lights of the great window, in three tiers
    material(TRIM) for (z = [19.6, 23.9]) box([-3.8, 0.7, z], [3.8, 0.95, z + 0.3]);
    // cornice, and the pierced balcony in front of the gable
    material(TRIM) { box([-5.6, -0.9, CORNICE - 1.9], [5.6, 0.4, CORNICE - 1.3]); box([-5.6, -0.7, CORNICE - 1.4], [5.6, 0.4, CORNICE - 0.9]); box([-5.6, -0.6, CORNICE + 0.2], [5.6, -0.3, CORNICE + 0.5]); }
    material(TRIM) for (i = [-12:12]) box([i * 0.44 - 0.1, -0.55, CORNICE - 1], [i * 0.44 + 0.1, -0.35, CORNICE + 0.3]);
  }
  // the gable of the nave's roof between the towers
  stand([-80, AXIS], [-80, AXIS - 1]) {
    openings() {
      material(WALL) translate([0, 0.9, 0]) rotate([90, 0, 0]) linear_extrude(0.9) polygon([[-5, 31], [5, 31], [5, CORNICE + 0.2], [0, 43.2], [-5, CORNICE + 0.2]]);
      translate([0, 0, 36.6]) tracery_window(1.9, 2.7, 2, "geometric", depth = 0.3, stone = TRIM, glass = GLASS, sides = WALL, ring = TRIM);
    }
    material(TRIM) { for (s = [-1, 1]) bar([s * 5, 0.2, CORNICE + 0.1], [0, 0.2, 43.4], 0.45); translate([0, 0.2, 43.2]) { box([-0.12, -0.12, 0], [0.12, 0.12, 2]); box([-0.6, -0.1, 1], [0.6, 0.1, 1.25]); } }
  }
  // the porch, and the row of martyrs over its arch
  stand([FRONT, AXIS], [FRONT, AXIS - 1]) {
    out = 3.3;
    material(PORCH) difference() {
      box([-6.4, -out, DEEP], [6.4, 0.1, 12.9]);
      for (i = [0:3]) translate([0, -out + 0.3 + i * 0.35, 0]) rotate([90, 0, 0]) linear_extrude(4) union() { arch("pointed", 5.4 - i * 0.4, 7.4 - i * 0.25); translate([-2.7 + i * 0.2, -2]) square([5.4 - i * 0.4, 3]); }
      translate([0, -0.4, 0]) rotate([90, 0, 0]) linear_extrude(4) union() { arch("pointed", 3.8, 6.4); translate([-1.9, -2]) square([3.8, 3]); }
      for (i = [0:9]) translate([(i - 4.5) * 0.92, -out + 0.45, 8.5]) rotate([90, 0, 0]) linear_extrude(1) arch("pointed", 0.72, 3);
      for (s = [-1, 1], i = [0, 1]) translate([s * (3.5 + i * 1), -out + 0.4, 3.9]) rotate([90, 0, 0]) linear_extrude(1) arch("pointed", 0.8, 3);
    }
    material("dark-timber") box([-1.85, -0.42, DEEP], [1.85, -0.36, 6.3]);
    material("black-iron") box([-0.03, -0.45, 0], [0.03, -0.38, 5.9]);
    for (i = [0:9]) translate([(i - 4.5) * 0.92, -out + 0.2, 8.6]) figure(1.9);
    for (s = [-1, 1], i = [0, 1]) translate([s * (3.5 + i), -out + 0.15, 4]) figure(1.8);
    material(TRIM) {
      for (i = [0:9]) translate([(i - 4.5) * 0.92, -out - 0.02, 10.9]) { cylinder(h = 1.5, r1 = 0.42, r2 = 0.16, $fn = 6); }
      box([-6.5, -out - 0.3, 12.7], [6.5, 0.1, 13.1]);
      box([-6.4, -out, 13], [6.4, -out + 0.3, 14.1]);
      box([-6.5, -out - 0.12, 14], [6.5, -out + 0.4, 14.3]);
      box([-6.5, -out - 0.12, 7.7], [6.5, -out + 0.1, 7.95]);
      box([-6.5, -out - 0.12, 2.9], [-3, -out + 0.1, 3.15]); box([3, -out - 0.12, 2.9], [6.5, -out + 0.1, 3.15]);
    }
    for (i = [-5:5]) material(i == 0 ? "gilding" : i % 2 == 0 ? "red-paint" : "deep-blue-paint") box([i * 1.05 - 0.22, -out - 0.06, 13.3], [i * 1.05 + 0.22, -out + 0.02, 13.85]);
    material("lead") box([-6.2, -out + 0.2, 12.9], [6.2, 0, 13.1]);
    // tall piers with statues on either side of the great window
    for (s = [-1, 1]) translate([s * 6, 0, 0]) {
      material(WALL) { box([-0.75, -2.2, DEEP], [0.75, 0.1, 15.6]); box([-0.7, -1.5, 15], [0.7, 0.1, 26]); box([-0.6, -1, 25.5], [0.6, 0.1, CORNICE - 1.5]); }
      material(TRIM) for (p = [[15.6, 2.2, 0.75], [26, 1.5, 0.7]]) translate([0, -p[1] + 0.35, p[0]]) { rotate(45) cylinder(h = 2.4, r1 = 0.62, r2 = 0.04, $fn = 4); }
      for (z = [18.5, 27.5]) translate([0, z < 20 ? -1.72 : -1.2, z]) figure(1.8);
      translate([0, -1.5, 0]) panelled(1.1, 21, 26, 2, 2);
    }
  }
}

for (s = [1, -1]) lower_tower(s);
// the cornice round the top of the older work
for (t = TOWERS) let (y0 = t > 0 ? 3.6 : -17, y1 = t > 0 ? 16.5 : -4.3) material(TRIM) {
  translate([FRONT - 1.5, y0 + 0.3, CORNICE - 0.5]) cube([12.8, y1 - y0 - 0.6, 0.5]);
  translate([FRONT - 1.8, y0, CORNICE]) cube([13.2, y1 - y0, 0.35]);
}
middle();
upper_tower(TOWERS[0], [false, false, true, true]);   // south, east, north, west
upper_tower(TOWERS[1], [false, false, false, false]);
