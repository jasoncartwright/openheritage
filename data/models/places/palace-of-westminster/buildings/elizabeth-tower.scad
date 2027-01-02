use <openheritage-1.scad>

// Published: 96 m to the tip, dials 6.9 m across and 55 m up (Big Ben, Wikipedia).
// Every other level and width is scaled from those on Commons 62277827 (clock and
// roofs) and 3668596 (shaft). The foot follows 193475662 and 28785543.
SHAFT = 6.1;       // half the width of the shaft, over its corner piers
CLOCK = 6.6;       // the same for the clock stage
FIELD = 4.1;       // half the width of the seven bays between the piers
BAY = FIELD * 2 / 7;
DIAL = 55;         // middle of the dials
R = 3.45;          // their glass
TOP = 96;

STONE = "pale-golden-stone";
TRIM = "smooth-buff-stone";
SHADE = "golden-stone";
BLUE = "deep-blue-paint";
CREAM = "warm-cream-paint";
GOLD = "gold-leaf";
IRON = "iron";
ROOF = "lead";

// ---- Small shapes ----

module sides() for (a = [0 : 90 : 270]) rotate(a) children();
module corners() for (a = [0 : 90 : 270]) rotate(a) children();
// A flat drawing on the side that faces -y, between two distances from the middle.
module plate(back, front) translate([0, -back, 0]) rotate([90, 0, 0]) linear_extrude(front - back) children();
module block(x, z, w, h, back, front) translate([x - w / 2, -front, z]) cube([w, front - back, h]);
module square_slab(half, z, h) translate([-half, -half, z]) cube([2 * half, 2 * half, h]);
// A moulding round all four sides, whose top sheds the rain.
module ring(half, z, h = 0.3, fall = 0.18, sunk = 0.3) {
  square_slab(half, z, h);
  translate([0, 0, z + h]) rotate(45) cylinder(r1 = half * sqrt(2), r2 = (half - sunk) * sqrt(2), h = fall, $fn = 4);
}
module lozenge(w, h) polygon([[0, -h / 2], [w / 2, 0], [0, h / 2], [-w / 2, 0]]);
module star(r) polygon([for (i = [0 : 7]) r * (i % 2 == 0 ? 1 : 0.55) * [cos(i * 45), sin(i * 45)]]);
module light(w, z, h) translate([0, z]) arch("pointed", w, h, $fn = 2);
module fleuron(s) {  // a gilt flower on a cresting
  cylinder(r1 = 0, r2 = 0.42 * s, h = 0.55 * s, $fn = 4);
  translate([0, 0, 0.55 * s]) cylinder(r1 = 0.42 * s, r2 = 0, h = 0.65 * s, $fn = 4);
}
module spirelet(r, h, m = TRIM) material(m) {
  cylinder(r = r, h = h * 0.47, $fn = 6);
  translate([0, 0, h * 0.42]) cylinder(r = r * 1.3, h = h * 0.05, $fn = 6);
  translate([0, 0, h * 0.47]) cylinder(r1 = r * 1.05, r2 = 0.02, h = h * 0.53, $fn = 6);
  for (i = [0 : 1]) translate([0, 0, h * (0.58 + i * 0.16)]) cylinder(r1 = r * (1.15 - i * 0.35), r2 = 0.02, h = h * 0.07, $fn = 4);
}

// ---- The shaft ----

// Storeys: [foot, head, whether the long windows are glazed].
TIERS = [[1.7, 7.5, true], [10.1, 17.1, true], [20.4, 27.5, true], [29.4, 36.5, true], [38.6, 46.2, true]];
// Carved bands between them: [foot, head].
BANDS = [[7.5, 10.1], [17.1, 20.4], [27.5, 29.4], [36.5, 38.6]];
BACK = 5.55;

function bay(i) = (i - 3) * BAY;
function glazed(i) = i == 1 || i == 2 || i == 4 || i == 5;

// The holes in the sheet of tracery: a tall light in four of the bays, and a blind pair in the rest.
module tier_holes(low, high) {
  head = high - 1.15;   // where the lights end and the tracery begins
  for (i = [0 : 6]) translate([bay(i), 0]) {
    if (glazed(i)) light(0.42, low + 0.4, head - low - 0.4);
    else light(0.6, low + 0.4, head - low - 0.4);
    translate([0, head + 0.55]) lozenge(0.55, 0.8);
  }
}
module band_holes(low, high) {
  tall = high - low - 0.35;
  for (i = [0 : 6]) translate([bay(i), low + 0.35]) {
    if (tall > 2.5) for (x = [-0.2, 0.2]) translate([x, 0.1]) arch("pointed", 0.3, tall * 0.6, $fn = 2);
    else translate([0, tall * 0.24]) lozenge(0.7, tall * 0.42);
    translate([0, tall * 0.79]) if (tall > 2.5) star(0.4); else lozenge(0.62, 0.66);
  }
}
// The corner piers have panels side by side, two high in each storey and one in each band.
module pier_holes(low, high, rows) let (tall = (high - low) / rows) for (s = [-1, 1], x = [-0.38, 0.38], k = [0 : rows - 1])
  translate([s * (FIELD + 0.83) + x, 0]) light(0.44, low + 0.2 + k * tall, tall - 0.4);

// The ribs between the bays, with a narrow front.
module rib(x, z, h) translate([x, -BACK, z]) linear_extrude(h) polygon([[-0.2, 0], [0, -0.48], [0.2, 0]]);

FOOT = TIERS[0][0];
HEAD = TIERS[4][1];

module walls() sides() {
  material(STONE) {
    plate(BACK - 0.05, BACK + 0.2) difference() {
      translate([-FIELD, FOOT]) square([2 * FIELD, HEAD - FOOT]);
      for (t = TIERS) tier_holes(t[0], t[1]);
      for (b = BANDS) band_holes(b[0], b[1]);
    }
    // A transom across each window, and a mullion up each blind panel.
    for (t = TIERS, i = [0 : 6]) let (tall = t[1] - t[0])
      if (glazed(i)) block(bay(i), t[0] + tall * 0.44, 0.44, 0.22, BACK, BACK + 0.15);
      else block(bay(i), t[0] + 0.4, 0.11, tall - 1.5, BACK - 0.05, BACK + 0.18);
    for (i = [0 : 7]) rib((i - 3.5) * BAY, FOOT, HEAD - FOOT);
    plate(SHAFT - 0.14, SHAFT) difference() {
      for (s = [-1, 1]) translate([s * (FIELD + 0.83) - 0.83, FOOT]) square([1.66, HEAD - FOOT]);
      for (t = TIERS) if (t[0] > 17) pier_holes(t[0], t[1], 2);
      for (b = BANDS) if (b[0] > 17) pier_holes(b[0] + 0.3, b[1], 1);
    }
  }
  material("leaded-panes") for (t = TIERS, i = [1, 2, 4, 5])
    block(bay(i), t[0] + 0.35, 0.5, t[1] - 1.1 - t[0] - 0.35, BACK - 0.05, BACK + 0.03);
}

// Strings of moulding, which step out over the piers and end in a carved boss.
module strings() material(TRIM) for (b = BANDS, z = b) {
  ring(6.02, z, 0.2, 0.2, 0.3);
  corners() translate([5.05, 5.05, z]) {
    square_slab(1.2, 0, 0.2);
    translate([0, 0, 0.2]) rotate(45) cylinder(r1 = 1.2 * sqrt(2), r2 = 0.95 * sqrt(2), h = 0.2, $fn = 4);
    if (z == b[1]) translate([1.05, 1.05, -0.3]) cylinder(r1 = 0.05, r2 = 0.3, h = 0.4, $fn = 6);
  }
}

// The corners are cut off, with a slim shaft up each.
module corner_core(half, low, high, wide = 2) corners() material(STONE) translate([0, 0, low]) linear_extrude(high - low)
  polygon([[half - wide, half - wide], [half, half - wide], [half, half - 0.42], [half - 0.42, half], [half - wide, half]]);

module shaft() {
  material(SHADE) square_slab(BACK, -0.8, 48.5);
  corner_core(SHAFT - 0.12, -0.8, 47.5);
  walls();
  strings();
  material(STONE) square_slab(6.3, -0.8, 1.9);
  material(TRIM) for (z = [1.1, 1.5]) ring(6.34 - (z - 1.1) * 0.3, z, 0.12, 0.2);
  foot();
}

// Clasping piers round the corners, as high as the third string, with a gable on each face.
module foot() corners() {
  material(STONE) translate([4.72, 4.72, -0.8]) cube([1.95, 1.95, 17.2]);
  material(TRIM) for (z = [1.3, 7.5, 10.1]) translate([4.6, 4.6, z]) cube([2.17, 2.17, 0.24]);
  for (t = [0, 1]) mirror([t, -t, 0]) translate([5.7, 6.67, 0]) rotate(180) {
    material(STONE) translate([0, 0, 0]) plate(-0.05, 0.1) difference() {
      translate([-0.97, 1.5]) square([1.94, 14.6]);
      for (x = [-0.42, 0.42], z = [[2, 5], [10.6, 2.5], [13.3, 2.5]]) translate([x, 0]) light(0.5, z[0], z[1]);
      for (x = [-0.42, 0.42]) translate([x, 8.9]) lozenge(0.6, 0.7);
    }
    material(TRIM) plate(-0.3, 0.16) polygon([[-1.03, 16.1], [1.03, 16.1], [0, 18]]);
    material(SHADE) plate(0, 0.19) translate([0, 16.65]) star(0.36);
  }
  material(TRIM) translate([5.7, 5.7, 16.4]) rotate(45) cylinder(r1 = 1.4, r2 = 0.5, h = 1.9, $fn = 4);
  translate([6.35, 6.35, 15.9]) spirelet(0.25, 3.2);
}

// ---- Under the clock ----

module corbels() {
  // The ribs spread into a row of hoods that carry the wider stage above.
  sides() {
    material(STONE) plate(BACK, 6.28) difference() {
      translate([-FIELD - 0.05, 45.5]) square([2 * FIELD + 0.1, 1.9]);
      for (i = [0 : 6]) translate([bay(i), 45.4]) arch("pointed", 0.86, 1.45, $fn = 4);
    }
    material(TRIM) for (i = [0 : 7]) translate([(i - 3.5) * BAY, -5.9, 0]) {
      for (k = [0, 1]) translate([-0.16, -0.24 - 0.28 * k, 45 + k * 0.9]) cube([0.32, 0.6, 2.2 - k * 0.9]);
    }
  }
  material(TRIM) {
    translate([0, 0, 46.9]) rotate(45) cylinder(r1 = 6.2 * sqrt(2), r2 = 6.6 * sqrt(2), h = 0.4, $fn = 4);
    ring(6.8, 47.55, 0.18, 0.24, 0.3);
    corners() translate([6.55, 6.55, 47.2]) sphere(r = 0.42, $fn = 8);
  }
}

module niches() {
  material(SHADE) square_slab(6.05, 47.4, 3.4);
  corner_core(CLOCK - 0.12, 47.4, 60.2);
  sides() {
    // A pierced front below, and seven niches above with a window in every other one.
    material(STONE) plate(6, 6.5) difference() {
      translate([-4.62, 47.7]) square([9.24, 2.9]);
      for (i = [0 : 6]) translate([bay(i) * 1.04, 0]) {
        light(0.78, 48.72, 1.42);
        translate([0, 48.22]) lozenge(0.8, 0.6);
      }
    }
    material("leaded-panes") for (i = [0 : 2 : 6]) plate(6, 6.1) translate([bay(i) * 1.04, 0]) light(0.5, 48.75, 1.15);
    // A canopied bracket on each pier.
    material(TRIM) for (i = [0 : 7]) translate([(i - 3.5) * BAY * 1.04, -6.5, 0]) {
      translate([0, 0, 48.7]) cylinder(r1 = 0.08, r2 = 0.36, h = 1.35, $fn = 5);
    }
    clock_pier(47.9, 50.3, 1);
    clock_pier(50.65, 59, 2);
  }
  material(TRIM) ring(6.64, 48.5, 0.08, 0.1, 0.2);
}

module clock_pier(low, high, rows) {
  tall = (high - low) / rows;
  material(STONE) for (s = [-1, 1]) plate(CLOCK - 0.14, CLOCK) difference() {
    translate([s * 5.43 - 0.75, low]) square([1.5, high - low]);
    for (x = [-0.34, 0.34], k = [0 : rows - 1]) translate([s * 5.43 + x, low + k * tall]) {
      light(0.42, 0.15, tall * (rows == 1 ? 0.8 : 0.66));
      if (rows > 1) translate([0, tall * 0.86]) lozenge(0.46, 0.5);
    }
  }
}

// ---- The dials ----

module annulus(r1, r2, n = 48) difference() { circle(r2, $fn = n); circle(r1, $fn = n); }
module spoke(a, r1, r2, w) rotate(-a) translate([-w / 2, r1]) square([w, r2 - r1]);
// Strokes of each Roman hour, as [foot, head, width], across the numeral.
function strokes(n) =
  n == 1 ? [[0, 0, 1]] : n == 2 ? [[-0.1, -0.1, 1], [0.1, 0.1, 1]] : n == 3 ? [[-0.19, -0.19, 1], [0, 0, 1], [0.19, 0.19, 1]]
  : n == 4 ? [[-0.26, -0.26, 1], [0.08, -0.07, 1], [0.08, 0.24, 0.5]] : n == 5 ? [[0, -0.15, 1], [0, 0.15, 0.5]]
  : n == 6 ? [[-0.1, -0.25, 1], [-0.1, 0.05, 0.5], [0.24, 0.24, 1]] : n == 7 ? [[-0.2, -0.33, 1], [-0.2, -0.06, 0.5], [0.12, 0.12, 1], [0.31, 0.31, 1]]
  : n == 8 ? [[-0.28, -0.4, 1], [-0.28, -0.15, 0.5], [0.01, 0.01, 1], [0.19, 0.19, 1], [0.37, 0.37, 1]]
  : n == 9 ? [[-0.26, -0.26, 1], [-0.1, 0.24, 1], [0.24, -0.1, 0.5]] : n == 10 ? [[-0.17, 0.17, 1], [0.17, -0.17, 0.5]]
  : n == 11 ? [[-0.27, 0.07, 1], [0.07, -0.27, 0.5], [0.27, 0.27, 1]] : [[-0.36, -0.06, 1], [-0.06, -0.36, 0.5], [0.13, 0.13, 1], [0.32, 0.32, 1]];

module iron_dial() {
  annulus(R - 0.1, R + 0.17);
  annulus(2.96, 3.03);
  annulus(2.02, 2.1, 48);
  for (m = [0 : 59]) spoke(m * 6, 3, R, m % 5 == 0 ? 0.13 : 0.055);
  for (h = [1 : 12]) {
    rotate(-h * 30) {
      for (s = strokes(h)) let (w = 0.1 * s[2]) polygon([[s[0] - w / 2, 2.14], [s[0] + w / 2, 2.14], [s[1] + w / 2, 2.9], [s[1] - w / 2, 2.9]]);
      translate([-0.33 - (h == 8 ? 0.13 : 0), 2.88]) square([0.66 + (h == 8 ? 0.2 : 0), 0.06]);
    }
  }
}

// The leading of the opal glass in the middle: rows of scales that grow outwards.
module leading() for (k = [0 : 1]) let (r = [0.5, 1.3][k], far = [1.3, 2.06][k], n = 12)
  for (i = [0 : n - 1]) let (a = (i + k % 2 / 2) * 360 / n, half = 180 / n, mid = (r + far) / 2)
    for (s = [-1, 1]) let (p = r * [cos(a), sin(a)], q = far * [cos(a + s * half), sin(a + s * half)], side = [-(q - p)[1], (q - p)[0]] / norm(q - p) * 0.01)
      polygon([p - side, q - side, q + side, p + side]);

module hour_hand() material(BLUE) plate(0.3, 0.36)
  polygon([[-0.14, -0.55], [0, -0.72], [0.14, -0.55], [0.1, -0.1], [0.11, 1], [0.27, 1.2], [0.2, 1.42], [0.1, 1.5], [0, 1.98],
    [-0.1, 1.5], [-0.2, 1.42], [-0.27, 1.2], [-0.11, 1], [-0.1, -0.1]]);
module minute_hand() material(BLUE) plate(0.42, 0.48)
  polygon([[-0.11, -0.95], [0, -1.12], [0.11, -0.95], [0.13, -0.5], [0.09, 0.2], [0.035, 3.2], [-0.035, 3.2], [-0.09, 0.2], [-0.13, -0.5]]);

// Gilt tracery in the corners of the square round each dial.
module spandrel() {
  intersection() {
    difference() { square(3.84); circle(3.78, $fn = 48); }
    union() {
      translate([3.18, 3.18]) annulus(0.43, 0.5, 8);
      for (t = [0, 1]) mirror([t, -t]) {
        translate([2.4, 3.47]) annulus(0.24, 0.31, 6);
      }
    }
  }
}
module roses() {
  translate([3.18, 3.18]) star(0.34);
  for (t = [0, 1]) mirror([t, -t]) { translate([2.4, 3.47]) lozenge(0.3, 0.3); translate([1.78, 3.64]) lozenge(0.36, 0.26); }
}

// The prayer under each dial, DOMINE SALVAM FAC REGINAM NOSTRAM VICTORIAM PRIMAM, with a stroke for each letter.
WORDS = [6, 6, 3, 7, 7, 9, 6];
function before(w) = w == 0 ? 0 : before(w - 1) + WORDS[w - 1] + 1;
module inscription(wide, high) for (w = [0 : 6], i = [0 : WORDS[w] - 1]) translate([(before(w) + i) * wide / 50 - wide / 2, 0]) square([wide / 50 * 0.5, high]);

module dial() {
  F = 6.42;  // the face of the iron square
  translate([0, 0, DIAL]) {
    material(CREAM) plate(6, F) translate([-4.08, -4.08]) square(8.16);
    material("fresh-white-paint") plate(F - 0.1, F + 0.05) circle(R, $fn = 48);
    material(BLUE) plate(F, F + 0.14) iron_dial();
    material("grey-paint") plate(F, F + 0.07) leading();
    material(CREAM) plate(F, F + 0.24) annulus(R + 0.17, R + 0.33);
    material(GOLD) {
      plate(F, F + 0.12) for (a = [0 : 90 : 270]) rotate(a) spandrel();
      plate(F, F + 0.18) for (a = [0 : 90 : 270]) rotate(a) roses();
      plate(F, F + 0.2) difference() { square(7.8, center = true); square(7.68, center = true); }
    }
    translate([0, -F, 0]) clock_hands() { hour_hand(); minute_hand(); }
    material(BLUE) plate(F, F + 0.56) circle(0.16, $fn = 12);
  }
  // The prayer, in gilt letters.
  material(CREAM) plate(6, F + 0.08) translate([-4.08, 50.42]) square([8.16, 0.5]);
  material(GOLD) {
    plate(F, F + 0.13) translate([0, 50.53]) inscription(7.8, 0.27);
    for (z = [50.4, 50.88]) block(0, z, 8.16, 0.05, F, F + 0.16);
  }
  // Chequered shafts at the sides, each with a crown.
  for (s = [-1, 1]) translate([s * 4.36, -6.5, 0]) {
    for (k = [0 : 30]) material(k % 2 == 0 ? CREAM : GOLD) translate([0, 0, 50.4 + k * 0.34]) cylinder(r = 0.3, h = 0.34, $fn = 6);
    material(GOLD) {
      for (z = [50.3, 54.95, 60.9]) translate([0, 0, z]) cylinder(r = 0.4, h = 0.2, $fn = 6);
      translate([0, 0, 61.05]) turned([[0.2, 0], [0.22, 0.35], [0.4, 0.55], [0.4, 0.68], [0.28, 0.95], [0.1, 1.1], [0.14, 1.25], [0, 1.5]], sides = 6);
    }
  }
  // Shields of St George, then a gilt parapet with a gable to each bay.
  material(CREAM) plate(6, F + 0.1) translate([-4.08, 59.12]) square([8.16, 0.62]);
  for (i = [0 : 5]) translate([(i - 2.5) * 1.32, 0, 59.43]) {
    material("fresh-white-paint") plate(F, F + 0.16) square([0.46, 0.5], center = true);
    material("red-paint") plate(F, F + 0.2) { square([0.11, 0.5], center = true); square([0.46, 0.11], center = true); }
  }
  for (i = [0 : 6]) translate([(i - 3) * 1.32, 0, 59.43]) {
    material("dark-green-paint") plate(F, F + 0.14) square([0.58, 0.4], center = true);
    material(GOLD) plate(F, F + 0.17) lozenge(0.42, 0.26);
  }
  material(GOLD) for (z = [59.08, 59.72]) block(0, z, 8.2, 0.07, F, F + 0.22);
  crest = [for (i = [0 : 6]) each [[(i - 3.5) * 1.17, 60.72], [(i - 3) * 1.17, 61.1]]];
  material(STONE) plate(6.15, 6.5) difference() {
    polygon(concat([[-4.1, 59.7]], crest, [[4.1, 60.72], [4.1, 59.7]]));
    for (i = [0 : 6]) translate([(i - 3) * 1.17, 60.25]) lozenge(0.56, 0.48);
  }
  material(GOLD) {
    plate(6.45, 6.56) for (i = [0 : 6]) translate([(i - 3) * 1.17, 60.25]) { difference() { lozenge(1.06, 0.92); lozenge(0.9, 0.76); } }
    plate(6.1, 6.56) polygon(concat(crest, [for (i = [13 : -1 : 0]) crest[i] + [0, 0.12]]));
  }
  for (i = [0 : 6]) translate([(i - 3) * 1.17, -6.33, 61.05]) {
    material(STONE) cylinder(r1 = 0.14, r2 = 0.09, h = 0.5, $fn = 4);
    material(GOLD) translate([0, 0, 0.45]) fleuron(0.45);
  }
}

module clock_stage() {
  niches();
  material(SHADE) square_slab(6.05, 50, 10);
  material(TRIM) {
    ring(6.68, 50.35, 0.14, 0.16);
    ring(6.72, 59.2, 0.2, 0.2);
  }
  sides() {
    dial();
    // Pierced parapet over the piers.
    material(STONE) for (s = [-1, 1]) plate(6.3, 6.6) difference() {
      translate([s * 5.6 - 0.95, 59.5]) square([1.9, 0.95]);
      for (i = [-1.5 : 1.5]) translate([s * 5.6 + i * 0.42, 0]) light(0.24, 59.68, 0.62);
    }
    material(TRIM) for (s = [-1, 1]) block(s * 5.6, 60.42, 2.1, 0.14, 6.2, 6.68);
  }
  corners() translate([6.3, 6.3, 0]) {
    // A beast that leans out, a pinnacle, and a flying prop to the belfry.
    material("dark-stone") rotate(45) {
      hull() { translate([0, -0.22, 58.95]) cube([0.3, 0.44, 0.6]); translate([1, -0.14, 59.25]) cube([0.2, 0.28, 0.4]); }
      translate([1.25, 0, 59.55]) sphere(r = 0.27, $fn = 6);
      for (s = [-1, 1]) bar([0.5, s * 0.2, 59.5], [0.15, s * 0.5, 60.05], 0.14);
    }
    spire_at = [-0.1, -0.1, 59.5];
    translate(spire_at) spirelet(0.33, 5);
    material(STONE) { bar([-0.15, -0.15, 61.6], [-0.95, -0.95, 62.9], 0.26); bar([-0.15, -0.15, 60.4], [-1, -1, 60.4], 0.3); }
  }
}

// ---- The belfry ----

BELL = 5.4;  // half its width
module belfry() {
  material("shadow") square_slab(4.5, 59.8, 4.5);
  material("lead") square_slab(6.1, 59.8, 0.25);
  sides() material(STONE) {
    plate(4.85, BELL - 0.12) difference() {
      translate([-4.6, 59.9]) square([9.2, 4.25]);
      for (i = [0 : 6]) translate([(i - 3) * 1.2, 0]) {
        light(0.8, 60.3, 3);
      }
    }
    for (i = [0 : 7]) { block((i - 3.5) * 1.2, 59.9, 0.24, 3.9, 5.1, BELL); }
    // Cusps in the heads.
    plate(4.95, 5.15) for (i = [0 : 6], s = [-1, 1]) translate([(i - 3) * 1.2, 0]) polygon([[s * 0.42, 62.55], [s * 0.14, 62.72], [s * 0.42, 62.9]]);
  }
  corner_core(BELL, 59.9, 64.2, 1.25);
  sides() for (s = [-1, 1]) material(STONE) plate(BELL - 0.02, BELL + 0.1) difference() {
    translate([s * 4.65 - 0.4, 60]) square([0.8, 4]);
    for (z = [60.3, 62]) translate([s * 4.65, 0]) light(0.44, z, 1.4);
  }
  material(TRIM) ring(BELL + 0.14, 63.8, 0.16, 0.1);
}

// ---- Roofs of cast iron, with gilt edges ----

// Iron railing of spikes and flowers round a square.
module cresting(half, z, high, n) sides() {
  material(IRON) translate([-half - 0.04, -half - 0.04, z + high * 0.42]) cube([2 * half + 0.08, 0.08, 0.09]);
  for (i = [0 : n - 1]) translate([(i - n / 2 + 0.5) * 2 * half / n, -half, z]) {
    if (i % 3 == 0) material(IRON) translate([-0.03, -0.03, 0.01]) cube([0.06, 0.06, high * 0.42 - 0.02]);
    material(GOLD) translate([0, 0, high * 0.42 + 0.1]) fleuron(high * 0.42);
  }
}

// A cornice of dark iron with painted shields and gilt bosses.
module iron_cornice(half, z, h, n, rich = true) {
  material(IRON) translate([0, 0, z]) rotate(45) cylinder(r1 = (half - 0.4) * sqrt(2), r2 = half * sqrt(2), h = h * 0.7, $fn = 4);
  material(IRON) square_slab(half + 0.04, z + h * 0.7, h * 0.3);
  sides() for (i = [0 : n - 1]) translate([(i - n / 2 + 0.5) * 2 * (half - 0.25) / n, 0, z + h * 0.45]) {
    shield(half - 0.2, h * 0.8, ["dark-green-paint", "dark-green-paint", CREAM][i % 3]);
    if (rich && i < n - 1) material(GOLD) translate([(half - 0.25) / n, -half + 0.17, 0]) rotate([90, 0, 0]) cylinder(r1 = h * 0.24, r2 = h * 0.1, h = 0.12, $fn = 6);
  }
}
module shield(at, s, colour) {
  outline = [[-0.38, 0.5], [0.38, 0.5], [0.38, -0.05], [0, -0.55], [-0.38, -0.05]] * s;
  material(GOLD) plate(at - 0.1, at + 0.13) polygon(outline);
  material(colour) plate(at + 0.1, at + 0.16) polygon(outline * 0.8);
}

// A gilt finial with a cross of leaves, on a corner.
module vane(z, h) {
  material(GOLD) {
    translate([0, 0, z]) cylinder(r = 0.1, h = h * 0.42, $fn = 4);
    translate([0, 0, z + h * 0.4]) turned([[0.1, 0], [0.19, 0.1], [0.06, 0.25]], sides = 4);
    for (a = [0, 90]) rotate(a) translate([0, 0, z + h * 0.74]) for (s = [-1, 1]) hull() {
      translate([s * 0.08, 0, 0]) cube([0.08, 0.07, 0.07], center = true);
      translate([s * 0.38, 0, 0]) cube([0.07, 0.07, 0.26], center = true);
    }
    translate([0, 0, z + h * 0.94]) fleuron(h * 0.05);
  }
  material(IRON) translate([0, 0, z + h * 0.4]) cylinder(r = 0.05, h = h * 0.58, $fn = 4);
}

// A roof through several heights, each [height, half its width].
module hipped(steps, m = ROOF) material(m) for (i = [0 : len(steps) - 2]) translate([0, 0, steps[i][0]]) rotate(45)
  cylinder(r1 = steps[i][1] * sqrt(2), r2 = steps[i + 1][1] * sqrt(2), h = steps[i + 1][0] - steps[i][0], $fn = 4);
function half_at(steps, z) = lookup(z, steps);
// Gilt leaves up the four edges.
module crockets(steps, n) {
  low = steps[0][0];
  high = steps[len(steps) - 1][0];
  corners() {
    for (i = [0 : len(steps) - 2]) let (a = steps[i], b = steps[i + 1]) material(IRON) bar([a[1], a[1], a[0]], [b[1], b[1], b[0]], 0.13);
    material(GOLD) for (k = [0.5 : n]) let (z = low + k / n * (high - low), x = half_at(steps, z) + 0.05) translate([x, x, z]) rotate(45) rotate([0, 55, 0]) fleuron(0.22);
  }
}

LOWER = [[64.9, 5.45], [66.6, 4.72], [68.6, 4.05], [71.4, 3.28]];
SPIRE = [[78, 2.5], [80.1, 1.95], [82.6, 1.36], [85.3, 0.84], [88, 0.45], [91, 0.2]];

module attic_window(z, w, h) {
  at = half_at(LOWER, z);
  back = half_at(LOWER, z + h * 1.6);
  gable = [[-w / 2, z], [w / 2, z], [w / 2, z + h], [0, z + h * 1.5], [-w / 2, z + h]];
  material(ROOF) plate(back - 0.2, at + 0.1) polygon(gable);
  material("shadow") plate(at, at + 0.13) light(w * 0.5, z + 0.15, h * 0.95);
  material(GOLD) {
    plate(at, at + 0.2) difference() { polygon(gable); light(w * 0.66, z - 0.1, h * 1.28); }
    translate([0, -at - 0.1, z + h * 1.45]) fleuron(0.3);
  }
}

module lower_roof() {
  iron_cornice(5.95, 64.1, 0.85, 9);
  hipped(LOWER);
  crockets(LOWER, 11);
  cresting(5.85, 64.95, 0.85, 26);
  sides() {
    for (i = [-1.5 : 1.5]) translate([i * 2.05, 0, 0]) attic_window(66, 0.72, 0.95);
    for (i = [-1 : 1]) translate([i * 1.95, 0, 0]) attic_window(68.5, 0.72, 0.95);
  }
  corners() translate([5.8, 5.8, 0]) {
    vane(64.9, 4.8);
    for (p = [[0.1, -0.7], [-0.7, 0.1]]) translate([p[0], p[1], 0]) {
      material(IRON) translate([0, 0, 64.9]) cylinder(r = 0.05, h = 2, $fn = 5);
      material(GOLD) translate([0, 0, 66.8]) fleuron(0.24);
    }
  }
}

LAMP = 2.85;  // half the lantern's width, where the Ayrton Light is
module lantern() {
  iron_cornice(3.62, 71.2, 0.5, 6, false);
  cresting(3.55, 71.7, 0.85, 14);
  material(IRON) { square_slab(1, 71.6, 5); square_slab(2.9, 71.6, 0.25); square_slab(2.8, 75.9, 0.6); }
  sides() {
    // Five open arches, and a narrow blind one at each end.
    material(CREAM) {
      plate(LAMP - 0.22, LAMP) difference() {
        translate([-LAMP, 74.4]) square([2 * LAMP, 2]);
        for (i = [-2 : 2]) translate([i * 0.85, 0]) { light(0.58, 73, 2.1); translate([0, 75.7]) lozenge(0.42, 0.9); }
      }
      for (s = [-1, 1]) block(s * 2.5, 71.7, 0.66, 4.8, LAMP - 0.25, LAMP - 0.04);
    }
    material(GOLD) {
      for (i = [-2.5 : 2.5]) block(i * 0.85, 71.7, 0.16, 4.8, LAMP - 0.2, LAMP + 0.1);
      for (s = [-1, 1], x = [2.43, 2.75]) block(s * x, 71.7, 0.09, 4.8, LAMP - 0.1, LAMP + 0.06);
      block(0, 72.5, 4.25, 0.08, LAMP - 0.15, LAMP - 0.05);
    }
  }
  // Gilt shafts that stand clear of the corners, tied back to the cornice.
  corners() {
    translate([3.5, 3.5, 0]) material(GOLD) {
      translate([0, 0, 71.3]) cylinder(r = 0.12, h = 4.3, $fn = 6);
      translate([0, 0, 74.3]) cylinder(r = 0.19, h = 0.14, $fn = 6);
      translate([0, 0, 75.6]) fleuron(0.5);
      bar([0, 0, 74.6], [-0.62, -0.62, 75.7], 0.09);
    }
    translate([3.05, 3.05, 0]) vane(77.3, 4.4);
  }
  iron_cornice(3.15, 76.3, 0.9, 5, false);
  cresting(3.05, 77.2, 0.9, 12);
  material(IRON) square_slab(2.7, 77, 1.05);
}

module lucarne(x, z, s) {
  at = half_at(SPIRE, z);
  material(ROOF) translate([x, 0, z]) plate(at - 0.5, at + 0.06) polygon([[-0.24, 0], [0.24, 0], [0, 0.5]] * s);
  material("shadow") translate([x, 0, z]) plate(at, at + 0.08) polygon([[-0.13, 0.03], [0.13, 0.03], [0, 0.32]] * s);
  material(GOLD) for (t = [-1, 1]) bar([x + t * 0.27 * s, -at - 0.04, z], [x, -at - 0.04, z + 0.56 * s], 0.08 * s);
}

module spire() {
  hipped(SPIRE);
  crockets(SPIRE, 16);
  sides() {
    for (x = [-1 : 1]) lucarne(x * 1.1, 79.9, 1);
    for (x = [-0.5, 0.5]) lucarne(x * 1.1, 82.5, 0.95);
    lucarne(0, 85.2, 0.85);
    lucarne(0, 87.9, 0.65);
  }
  // The crown, the spray of leaves, the orb and the cross.
  material(GOLD) {
    translate([0, 0, 90.7]) turned([[0.2, 0], [0.3, 0.1], [0.24, 0.25], [0.5, 0.62], [0.66, 0.7], [0.66, 0.85], [0.3, 0.9], [0.14, 1.3], [0.09, 1.6], [0.07, 4], [0, 4.1]], sides = 8);
    for (a = [0 : 45 : 315]) rotate(a) translate([0.62, 0, 91.5]) fleuron(0.3);
    for (a = [0 : 45 : 315]) rotate(a) {
      bar([0.05, 0, 92.5], [0.4, 0, 93.2], 0.07);
      bar([0.4, 0, 93.2], [0.68, 0, 93.1], 0.07);
      bar([0.68, 0, 93.1], [0.78, 0, 92.8], 0.07);
      translate([0.78, 0, 92.75]) sphere(r = 0.13, $fn = 6);
    }
    translate([0, 0, 94.9]) sphere(r = 0.3, $fn = 8);
    translate([0, 0, 94]) sphere(r = 0.16, $fn = 8);
    translate([-0.055, -0.055, 95]) cube([0.11, 0.11, TOP - 95]);
    translate([-0.3, -0.055, 95.5]) cube([0.6, 0.11, 0.12]);
  }
}

shaft();
corbels();
clock_stage();
belfry();
lower_roof();
lantern();
spire();
