use <openheritage-1.scad>

// The Mausoleum, built as the ruin of a Roman arch: two hollow masses of brick and rough stone with a paved way between them.
// The great arch that joined them has gone. x runs along the way, towards the lawn in the east, and y is north across it.
// The laser survey hardly sees it under its trees. Sizes are counted from courses of brick (75 mm each) in
// commons-122771072 and carried to the rest by proportion, and agree roughly with the survey's heights of 2016.
WAY = 3.4;               // width of the paved way
WIDE = 1.85;             // each mass, across
LONG = 4.2;              // and along the way
WALL = 0.42;
LEDGE = 2.1;             // the string course, 28 courses up
PLASTER = "carved-stone";
DIRT = "stained-concrete";   // plaster that has gone brown
BRICK = "old-red-brick";
ROUGH = "stained-rubble";
HALF = LONG / 2;

// A niche with a round head, hollowed into a wall. Use it inside difference().
module niche(w, h, deep) translate([0, -0.01, 0]) intersection() {
  slab(deep, 0.02) arch("round", w, h);
  union() { scale([1, deep / (w / 2), 1]) translate([0, 0, -0.01]) cylinder(r = w / 2, h = h - w / 2 + 0.01, $fn = 16); translate([0, 0, h - w / 2]) scale([1, deep / (w / 2), 1]) sphere(r = w / 2, $fn = 16); }
}
// A broken edge: a core of rubble with flat, uneven stones sticking out of it, from one height to another. Most are pale stone,
// some are grey, and here and there is brick.
KINDS = ["weathered-stone", "carved-grey-stone", "stained-rubble", "old-red-brick", "weathered-stone", "stained-rubble", "carved-stone"];
module stones(at, low, high, seed, size = 0.42, brick = false) {
  n = ceil((high - low) / 0.17); r = rands(-1, 1, n * 6, seed); kind = rands(0, len(KINDS) - 0.01, n, seed + 1);
  material(brick ? BRICK : ROUGH) translate([at[0] - size * 0.36, at[1] - size * 0.36, low]) cube([size * 0.72, size * 0.72, high - low - 0.05]);
  for (i = [0 : n - 1]) material(brick && kind[i] > 2 ? BRICK : KINDS[floor(kind[i])]) translate([at[0] + r[i * 6] * 0.1, at[1] + r[i * 6 + 1] * 0.1, low + i * 0.17]) rotate([r[i * 6 + 2] * 12, r[i * 6 + 3] * 12, r[i * 6 + 4] * 90]) {
    u = rands(0.65, 1.15, 14, seed * 7 + i);
    wide = size * (0.6 + 0.16 * r[i * 6 + 5]);
    hull() for (k = [0 : 6], h = [0, 1]) translate([wide * u[k + 7 * h] * cos(k * 51.4), wide * 0.85 * u[k + 7 * h] * sin(k * 51.4), h * (0.11 + 0.09 * u[k])]) cube(0.01);
  }
}
// Uneven patches on a wall, as in stand(): each [along, height, how wide, how high, material].
module patchy(list, seed, proud = 0.014) for (i = [0 : len(list) - 1]) let (p = list[i], u = rands(0.4, 1.25, 20, seed + i * 17)) material(p[4])
  slab(0.02, proud + i * 0.0015) polygon([for (k = [0 : 19]) [p[0] + p[2] / 2 * u[k] * cos(k * 18), p[1] + p[3] / 2 * u[k] * sin(k * 18)]]);
// The wall beside the way, seen from the way: an arch into the chamber between two piers, each with two niches, one over the other.
module side(tops) material(PLASTER) difference() {
  slab(WALL) difference() { polygon(concat([[0, -0.6], [LONG, -0.6]], [for (i = [len(tops) - 1 : -1 : 0]) tops[i]])); translate([HALF + 0.1, -0.1]) arch("round", 1.55, 3); }
  for (x = [0.75, LONG - 0.6]) { translate([x, 0, 1.35]) niche(0.42, 0.95, 0.28); translate([x, 0, 0.55]) niche(0.46, 0.45, 0.28); }
}
// Red brick shows in the ring of the arch and where the plaster has come off, and damp has stained the rest.
module patches(seed) difference() {
  union() {
    material(BRICK) slab(0.02, 0.012) translate([HALF + 0.1, 0]) difference() { intersection() { arch("round", 2.05, 3.22); translate([-2, 2]) square([4, 3]); } translate([-2, 2]) rotate(8) square([1.1, 0.5]); }
    patchy([[0.3, 2.2, 0.5, 1.5, BRICK], [LONG - 0.35, 0.9, 0.5, 0.9, BRICK], [LONG - 0.3, 3.1, 0.55, 0.8, BRICK], [HALF + 0.2, 3.28, 1.3, 0.3, BRICK], [0.35, 0.35, 0.9, 0.9, DIRT], [LONG - 0.6, 0.25, 1, 0.8, DIRT], [1.15, 2.9, 0.5, 0.9, DIRT], [LONG - 0.9, 2.6, 0.45, 0.8, DIRT], [0.9, 3.6, 0.8, 0.5, DIRT]], seed);
  }
  material(PLASTER) slab(1, 1) {
    translate([HALF + 0.1, -0.1]) arch("round", 1.55, 3);
    for (x = [0.75, LONG - 0.6]) { translate([x, 1.35]) arch("round", 0.42, 0.95); translate([x, 0.55]) arch("round", 0.46, 0.45); }
    polygon([[-1, 6], [-1, 4], [0.1, 3.65], [0.3, 3.95], [0.85, 3.65], [1.2, 3.38], [3, 3.33], [3.2, 3.85], [LONG - 0.25, 3.8], [LONG - 0.1, 3.5], [LONG + 1, 3.5], [LONG + 1, 6]]);
  }
}
// The brick wall across an end, with a narrow opening under the string course, as on the side away from the lawn.
module west(tops) {
  difference() {
    union() {
      material(PLASTER) slab(WALL, 0.03) polygon([[0.05, 0.1], [0.4, 0.3], [WIDE - 0.1, 0.15], [WIDE, 0.5], [WIDE, LEDGE - 0.15], [1.2, LEDGE - 0.02], [0, LEDGE - 0.02]]);
      material(BRICK) slab(WALL) polygon(concat([[0, -0.9], [WIDE, -0.9]], [for (i = [len(tops) - 1 : -1 : 0]) tops[i]]));
      material(BRICK) slab(0.02, 0.06) translate([0, LEDGE]) square([WIDE, 0.09]);
    }
    material(BRICK) slab(0.6, 1) translate([0.72, 1.15]) square([0.42, LEDGE - 1.2]);
  }
  difference() {
    patchy([[0.2, 0.3, 0.9, 0.9, BRICK], [1, 0.2, 1.5, 0.5, BRICK], [1.6, 1.95, 0.5, 0.5, BRICK], [0.3, 1.98, 0.7, 0.3, BRICK], [1.4, 2.3, 0.8, 0.3, PLASTER], [0.4, 2.25, 0.6, 0.25, PLASTER]], 700, 0.034);
    material(BRICK) slab(0.3, 1) translate([0.72, 1.15]) square([0.42, LEDGE - 1.2]);
  }
}

// ---------- The north mass ----------
translate([0, WAY / 2, 0]) {
  stand([-HALF, 0], [HALF, 0]) { side([[0, 4.1], [0.5, 4.2], [0.9, 3.7], [1.2, 3.4], [3, 3.4], [3.2, 3.9], [LONG - 0.25, 4], [LONG - 0.2, 3.6], [LONG - 0.1, 3.5], [LONG - 0.1, -0.6]]); patches(800); }
  // Towards the lawn: a tall slot between two rough piers, open nearly to the ground, with a broken arch over an old beam.
  // Through it you look into the chamber, and daylight shows at the top.
  translate([HALF, 0, 0]) {
    difference() {
      union() {
        material(ROUGH) box([-0.72, 0.05, -0.6], [-0.06, 0.62, 3.9]);
        material(ROUGH) box([-0.72, 1.2, -0.6], [-0.06, 1.6, 4.2]);
        material(BRICK) box([-0.74, 1.55, -0.6], [-0.04, WIDE, 3.9]);
        material(BRICK) box([-0.7, 0.1, 3], [-0.08, 1.75, 4]);
      }
      material(DIRT) translate([0, 0.91, 0.26]) rotate(90) slab(1, 0.2) arch("round", 0.66, 2.86);
    }
    stones([-0.12, 0.33], -0.2, 3.9, 11, 0.5); stones([-0.3, 0.2], 2.4, 4.1, 21, 0.42);
    stones([-0.12, 1.43], -0.2, 2.1, 41, 0.34); stones([-0.14, 1.45], 2.1, 4.35, 71, 0.44); stones([-0.3, 1.7], 3.5, 4.55, 91, 0.4, true);
    stones([-0.3, 0.75], 3.35, 4.15, 101, 0.46, true); stones([-0.3, 1.1], 3.3, 4, 121, 0.46); stones([-0.3, 0.35], 3.8, 4.4, 131, 0.4, true);
    rotate(90) translate([0, 0.04, 0]) patchy([[1.72, 1.2, 0.2, 1, PLASTER], [1.7, 3, 0.2, 0.7, ROUGH]], 640);
    material("timber") box([-0.55, 0.45, 2.5], [-0.38, 1.4, 2.66]);
    material("worn-flagstone") { box([-0.6, 0.5, 0.02], [0.14, 1.3, 0.24]); box([-0.1, 0, -0.4], [0.3, 0.66, 0.12]); }
  }
  // The far wall of the chamber, seen through the slot: plaster with a niche, worn through to brick.
  translate([-HALF + 0.45, 0, 0]) rotate(90) {
    material(PLASTER) difference() { slab(0.2) translate([0.35, -0.5]) square([1.4, 4]); translate([1, 0, 1.3]) niche(0.45, 1.1, 0.16); }
    patchy([[0.9, 0.55, 0.9, 0.9, BRICK], [1.3, 2.9, 0.5, 0.7, DIRT], [0.58, 2, 0.3, 1.2, DIRT]], 610);
  }
  // A brick pier stands out to the north behind it, and steps down.
  material(BRICK) {
    box([0.2, WIDE - 0.3, -0.9], [HALF - 0.55, WIDE + 0.6, 3.75]); box([0.3, WIDE - 0.3, 3.7], [HALF - 0.55, WIDE + 0.35, 4.05]); box([0.4, WIDE - 0.3, 4], [HALF - 0.55, WIDE + 0.14, 4.5]);
    box([0.18, WIDE - 0.3, LEDGE], [HALF - 0.52, WIDE + 0.64, LEDGE + 0.08]);
    box([-HALF + 0.1, WIDE - 0.45, -0.9], [-0.6, WIDE, 2.6]); box([-HALF + 0.1, WIDE - 0.45, 2.5], [-1.3, WIDE, 3.4]);
  }
  translate([-HALF, 0, 0]) stand([0, WIDE], [0, 0]) mirror([1, 0, 0]) translate([-WIDE, 0, 0]) west([[0, 3.9], [0.15, 3.9], [0.17, 4.12], [0.55, 4.1], [0.57, 4.42], [0.8, 4.5], [1.05, 4.42], [1.1, 4.2], [1.4, 4.2], [1.42, 3.9], [1.7, 3.85], [1.72, 3.6], [WIDE, 3.6]]);
  stones([-HALF + 0.05, 0.1], -0.6, 4, 151, 0.42); stones([-1.6, 0.9], 4.1, 4.6, 181, 0.5, true); stones([-1.8, 0.5], 4, 4.4, 191, 0.45);
}

// ---------- The south mass, which still has its tallest corner ----------
translate([0, -WAY / 2, 0]) {
  stand([HALF, 0], [-HALF, 0]) { side([[0.1, -0.6], [0.1, 3.7], [0.3, 4], [1.05, 4], [1.1, 3.5], [3, 3.35], [3.05, 4.35], [LONG, 4.35]]); patches(900); }
  // The moulded top of the far pier.
  material(PLASTER) { box([-HALF + 0.1, -0.45, 4.3], [-HALF + 1.15, 0.08, 4.4]); box([-HALF + 0.05, -0.45, 4.4], [-HALF + 1.2, 0.14, 4.5]); }
  translate([HALF, 0, 0]) {
    // Towards the lawn: a deep round-headed niche over a block of stone. Its back is broken through into the chamber.
    difference() {
      union() {
        material(ROUGH) box([-0.7, -WIDE, -0.6], [-0.03, -0.1, 3.2]);
        material(PLASTER) rotate(90) slab(0.3) polygon([[-WIDE - 0.02, -0.6], [-0.75, -0.6], [-0.68, 0.3], [-0.8, 0.7], [-0.72, 1.2], [-0.84, 1.6], [-1, 1.72], [-1.3, 1.78], [-1.38, 1.95], [-WIDE - 0.02, 1.93]]);
      }
      material(PLASTER) translate([0, -1.24, 0.42]) rotate(90) slab(0.42, 0.2) arch("round", 0.62, 1.26);
      material(DIRT) translate([0, -1.24, 0.42]) rotate(90) slab(1, 0.2) polygon([[-0.24, 0.2], [0, 0.14], [0.2, 0.24], [0.27, 0.5], [0.24, 0.85], [0.1, 1.1], [-0.1, 1.12], [-0.22, 0.95], [-0.2, 0.7], [-0.27, 0.45]]);
    }
    material(DIRT) box([-0.3, -WIDE - 0.05, -0.5], [0.08, -0.85, 0.42]);
    rotate(90) { patchy([[-1.7, 2.6, 0.35, 1, BRICK], [-0.45, 1, 0.35, 0.7, BRICK], [-1.1, 2.4, 0.7, 0.4, PLASTER], [-0.5, 2.1, 0.5, 0.6, PLASTER], [-0.55, 0.2, 0.6, 0.5, DIRT], [-1.2, 2.9, 0.9, 0.25, BRICK]], 660, 0.01); patchy([[-1.7, 0.2, 0.25, 0.6, DIRT]], 670, 0.006); }
    // The corner beside the way, then a course that sticks out, a dark bulge, and the tall corner of stone and broken brick.
    stones([-0.08, -0.2], -0.3, 3.1, 211, 0.4); stones([-0.2, -0.5], 1.9, 3.2, 221, 0.34);
    for (i = [0 : 6]) let (q = rands(-1, 1, 4, 231 + i)) material(i % 3 == 1 ? BRICK : ROUGH) translate([-0.16, -1.72 + i * 0.25, 2.98 + 0.05 * q[0]]) rotate([q[1] * 7, 0, q[2] * 14]) cube([0.34 + 0.06 * q[3], 0.3, 0.1], center = true);
    material(BRICK) { box([-0.95, -WIDE + 0.15, 3], [-0.12, -0.15, 4.2]); box([-0.9, -WIDE + 0.2, 4.1], [-0.18, -0.65, 5.3]); }
    for (y = [-1.6, -1.2, -0.8, -0.38]) stones([-0.14 + 0.06 * sin(y * 200), y], 3.05, 4.15 + 0.15 * sin(y * 300), round(241 - y * 20), 0.54);
    for (x = [-0.45, -0.8]) stones([x, -0.18], 3.7, 4.4, round(281 - x * 10), 0.5);
    stones([-0.25, -1.55], 4.1, 6.05, 301, 0.44); stones([-0.2, -1.15], 4.1, 6.15, 311, 0.42); stones([-0.3, -0.75], 4.1, 5.35, 321, 0.44, true); stones([-0.2, -0.5], 4.1, 4.75, 325, 0.42, true);
    stones([-0.75, -1.5], 4.1, 5.9, 341, 0.44, true); stones([-0.8, -1.05], 4.1, 5.5, 351, 0.44); stones([-0.75, -0.7], 4.1, 5, 361, 0.44, true);
    stones([-0.45, -1.35], 5.8, 6.4, 395, 0.5); stones([-0.3, -1.6], 5.3, 5.8, 399, 0.4, true);
  }
  // Behind, a brick pier that stands out to the south, and the chamber's back wall with its own niches.
  material(BRICK) { box([0.3, -WIDE - 0.6, -0.9], [HALF - 0.55, -WIDE + 0.3, 3.5]); box([0.5, -WIDE - 0.35, 3.4], [HALF - 0.55, -WIDE + 0.3, 3.8]); box([-HALF + 0.1, -WIDE, -0.9], [0.4, -WIDE + 0.1, 3.3]); }
  material(PLASTER) stand([HALF - 0.5, -WIDE + 0.35], [-HALF + 0.3, -WIDE + 0.35]) difference() { slab(0.3) translate([0, -0.5]) square([3.4, 3.75]); for (x = [0.85, 2.75]) { translate([x, 0, 1.35]) niche(0.42, 0.95, 0.28); translate([x, 0, 0.55]) niche(0.46, 0.45, 0.28); } }
  translate([-HALF, 0, 0]) stand([0, 0], [0, -WIDE]) west([[0, 4.2], [0.3, 4.3], [0.32, 4.6], [0.6, 4.62], [0.65, 4.9], [1.1, 4.85], [1.15, 4.6], [1.5, 4.55], [1.52, 4.2], [WIDE, 4.15]]);
  material(BRICK) translate([-HALF, 0, 0]) stand([0, 0], [0, -WIDE]) slab(0.02, 0.03) difference() { translate([0.5, 3]) square([0.75, 0.6]); translate([0.58, 3.08]) square([0.59, 0.44]); }
  stones([-HALF + 0.05, -0.1], -0.6, 4.2, 411, 0.42); for (y = [-0.5, -0.9, -1.4]) stones([-HALF + 0.35, y], 4.4, 4.9, round(451 - y * 10), 0.5, true);
}

// Brick paving between them, a step above the path at the far end.
material(BRICK) box([-HALF - 0.1, -WAY / 2 - 0.1, -0.95], [HALF - 0.05, WAY / 2 + 0.1, 0.04]);
material("brown-setts") box([-HALF - 0.1, -WAY / 2 - 1.5, 0], [HALF - 0.05, WAY / 2 + 1.5, 0.08]);
material("worn-flagstone") { box([-HALF - 0.3, -WAY / 2, -0.06], [-HALF, WAY / 2, 0.1]); box([HALF - 0.15, -WAY / 2, -0.3], [HALF + 0.3, WAY / 2, 0.07]); }
// A small sign on the grass in front.
material("dark-timber") box([HALF + 3.96, -0.25, -0.3], [HALF + 4.02, -0.19, 0.6]);
material("cream-paint") box([HALF + 4.01, -0.5, 0.5], [HALF + 4.05, 0, 0.9]);
