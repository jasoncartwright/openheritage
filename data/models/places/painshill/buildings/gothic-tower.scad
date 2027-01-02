use <openheritage-1.scad>

// The Gothic Tower: four storeys of brick, a stair in a round turret at one corner, and battlements. Zero is the middle of the
// square. The front, with the large window that is seen from the lawn, faces -y, which is south-east. The turret is at the
// north corner (+x, +y) and the raised square pier at the east corner (+x, -y).
// Roof, parapets and the cap are from the laser survey of 2023. The rest was measured in a photograph of 2025, whose camera was
// fitted to those heights, and checked in a second one from further off.
HALF = [3.01, 2.95, 2.89, 2.83];     // half the width of each storey. It steps in at every band
BANDS = [4.24, 8.28, 12.48];         // tops of the brick bands
FOOT = -1.6;                         // the ground falls about 0.7 m from west to east
ROOF = 17.72;                        // laser
SILL = 18.73;
TOP = 19.38;                         // laser
PARAPET = 3.07;
STAIR = [3.04, 3.04];                // middle of the turret, laser
ROUND = [1.68, 1.62, 1.57, 1.52];     // its radius, storey by storey
CROWN = 1.84;                        // radius of its battlements
BRICK = "garden-brick";               // mottled already, and mixed with patches of the next three
MIX = ["brown-brick", "old-red-brick", "worn-brick"];       // on the sides in the sun
SHADED = ["brick", "brown-brick", "old-red-brick"];        // brighter ones for the front and the turret, which the map's sun never reaches
LIME = "limewashed-brick";            // what is left of the limewash, mostly low down
TRIM = "worn-brick";
BACK = "dark-brick";                  // behind the small arches
ARCH = "orange-brick";                // the bricks set on edge over the windows and the small arches
COPING = "carved-grey-stone";

levels = concat([FOOT], BANDS, [17.6]);
module sides(list) for (a = list) rotate(a) children();
module at_stair() translate([STAIR[0], STAIR[1], 0]) children();

// A lancet with a white wooden frame of two lights, under a hood of grey stone.
module lancet(storey) translate([0, 0, [1.44, 5.28, 9.3][storey]]) tracery_window(0.84, 1.76, lights = 2, style = "Y", rise = 0.72, depth = 0.2, stone = "white-paint", glass = "leaded-panes", bar = 0.06, sides = BRICK);
module great_window() translate([0, 0, 13.25]) tracery_window(1.26, 2.7, lights = 2, style = "Y", rise = 0.95, depth = 0.07, stone = "white-paint", glass = "window-glass", bar = 0.09, sides = BRICK);

// An uneven patch of other bricks, flat, about [0, 0]. Its edges step in and out by courses, as bricks do.
module patch(seed, wide, high) let (n = max(2, round(high / 0.3)), r = rands(0, 1, 2 * n, seed), step = high / n,
  half = function(i, k) wide * (0.28 + 0.25 * sin(180 * (i + 0.5) / n) * r[i * 2 + k] + 0.08 * r[i * 2 + k]))
  polygon(concat([for (i = [0 : n - 1], e = [0, 1]) [half(i, 0), (i + e) * step - high / 2]], [for (i = [n - 1 : -1 : 0], e = [1, 0]) [-half(i, 1), (i + e) * step - high / 2]]));
// Cuts the face of a wall back by the thickness of a brush stroke, so that it can be another brick there.
module face(depth = 0.012) rotate([90, 0, 0]) translate([0, 0, -depth]) linear_extrude(1) children();
function spot(seed, from, to) = rands(from, to, 1, seed)[0];
module mottle(side, i) let (low = max(levels[i], -0.6), high = levels[i + 1], count = 14) translate([0, -HALF[i], 0]) {
  for (k = [0 : count - 1]) let (id = side * 1000 + i * 100 + k)
    material((side < 2 ? SHADED : MIX)[k % 3]) face() translate([spot(id, -2.6, 2.6), spot(id + 7000, low + 0.3, high - 0.4)]) patch(id, spot(id + 50, 0.9, 2.2), spot(id + 60, 0.5, 1.5));
  for (k = [0 : [9, 5, 2, 0][i] + (side == 1 && i < 2 ? 7 : 0)]) let (id = side * 3000 + i * 170 + k)
    if (i < 3) material(LIME) face(0.014) translate([spot(id, -2.6, 2.6), low + 0.2 + (high - low - 0.6) * pow(spot(id + 9000, 0, 1), 1.4)]) patch(id, spot(id + 50, 0.6, 1.9), spot(id + 60, 0.3, 0.9));
}

// The walls, with a window in the middle of each storey. Nobody has photographed the north-west side.
openings() {
  difference() {
    for (i = [0 : 3]) material(BRICK) box([-HALF[i], -HALF[i], levels[i]], [HALF[i], HALF[i], levels[i + 1]]);
    for (side = [0 : 3], i = [0 : 3]) rotate(side * 90) intersection() { mottle(side, i); material(BRICK) translate([0, 0, levels[i]]) box([-HALF[i] + 0.02, -9, 0.02], [HALF[i] - 0.02, 0, levels[i + 1] - levels[i]]); }
  }
  sides([0, 90, 270]) {
    for (i = [0 : 2]) translate([0, -HALF[i], 0]) lancet(i);
    translate([0, -HALF[3], 0]) great_window();
  }
}
// What frames the windows.
module head_band(width, rise, wide, from) difference() {
  translate([0, -from]) arch("pointed", width + 2 * wide, rise + from + wide * 1.25, rise + wide * 1.25);
  translate([0, -from - 1]) arch("pointed", width, rise + from + 1, rise);
  translate([-3, -from - 2]) square([6, 2]);
}
sides([0, 90, 270]) {
  for (i = [0 : 2]) translate([0, -HALF[i], [2.48, 6.32, 10.34][i]]) {
    material(COPING) slab(0.05, 0.07) head_band(0.94, 0.78, 0.09, 0.12);
    material(COPING) for (s = [-1, 1]) translate([s * 0.58, 0, -0.14]) box([-0.11, -0.07, 0], [0.11, 0.05, 0.07]);
    material(ARCH) slab(0.05, 0.02) head_band(1.1, 0.86, 0.17, 0);
  }
  translate([0, -HALF[3], 0]) {
    material(ARCH) translate([0, 0, 15]) slab(0.05, 0.02) head_band(1.28, 0.96, 0.22, 0);
    material(TRIM) box([-0.64, -0.03, 12.4], [0.64, 0.05, 13.2]);
    material(COPING) box([-0.68, -0.06, 13.18], [0.68, 0.05, 13.25]);
    // The sash bars.
    material("white-paint") { box([-0.52, -0.03, 14.4], [0.52, 0.06, 14.47]); for (s = [-1, 1]) { box([s * 0.28 - 0.012, 0, 13.3], [s * 0.28 + 0.012, 0.06, 15.3]); for (z = [13.72, 14.1, 14.85]) box([s * 0.28 - 0.25, 0, z], [s * 0.28 + 0.25, 0.06, z + 0.022]); }
      // Little cusped arches at the top of the lower half.
      for (s = [-1, 1], k = [-1, 1]) translate([s * 0.28 + k * 0.25, 0.02, 14.42]) rotate([-90, 0, 0]) linear_extrude(0.03) polygon([[0, 0], [-k * 0.24, 0], [-k * 0.12, 0.09], [-k * 0.1, 0.17], [-k * 0.03, 0.2], [0, 0.34]]); }
  }
}
// Bands of darker brick, round the turret as well.
module band(half, round, top, high, out) material(TRIM) {
  box([-half - out, -half - out, top - high], [half + out, half + out, top]);
  at_stair() translate([0, 0, top - high]) cylinder(r = round + out, h = high, $fn = 28);
}
for (i = [0 : 2]) { band(HALF[i + 1], ROUND[i + 1], BANDS[i], 0.24, 0.13); band(HALF[i + 1], ROUND[i + 1], BANDS[i] - 0.2, 0.11, 0.1); }

// The turret. side_of() is a thin slice off one of its flat sides, between two heights.
module side_of(r, a, k, low, high, depth) translate([0, 0, low]) linear_extrude(high - low) let (in = r - depth / cos(a / 2), from = k * a, to = (k + 1) * a)
  polygon([in * [cos(from), sin(from)], 2 * r * [cos(from), sin(from)], 2 * r * [cos(to), sin(to)], in * [cos(to), sin(to)]]);
at_stair() {
  difference() {
    for (i = [0 : 3]) material(BRICK) translate([0, 0, levels[i]]) cylinder(r = ROUND[i], h = (i == 3 ? 20.5 : levels[i + 1]) - levels[i], $fn = 28);
    // One flat side of the turret after another, from the east round to the west. Limewash covers its foot and dies out upwards.
    for (k = [-9 : 15], i = [0 : 3]) let (r = ROUND[i], a = 360 / 28, low = max(levels[i], -0.6), high = i == 3 ? 20 : levels[i + 1] - 0.35) {
      for (z = [low : 0.45 : high - 0.45]) let (id = 40000 + k * 211 + round(z * 20), chance = spot(id, 0, 1), up = z - 2 - 1.3 * sin(k * 33) - 0.7 * sin(k * 71))
        if (chance > 0.16 + up * 0.28 && i < 2 && up < 3.2) material(LIME) side_of(r, a, k, z, z + (spot(id + 9, 0, 1) > 0.5 ? 0.45 : 0.3), 0.014);
        else if (spot(40 + floor(k / 2) * 17 + floor(z / 0.9 + k % 2 * 0.5) * 91, 0, 1) > 0.62) material(SHADED[floor(spot(900 + floor(k / 3) * 7 + floor(z / 1.8), 0, 2.99))]) side_of(r, a, k, z, z + 0.45, 0.012);
    }
    // The door from the roof.
    material("timber") rotate(-45) translate([0, -ROUND[3] * 0.99, ROOF + 0.12]) slab(0.06, 1) arch("pointed", 0.8, 2.05, 0.55);
  }
  material(TRIM) translate([0, 0, 17.2]) cylinder(r = ROUND[3] + 0.06, h = 0.13, $fn = 28);
  material("black-iron") rotate(-45) for (z = [0.45, 1.05, 1.65]) box([-0.05, -ROUND[3] * 0.97, ROOF + 0.1 + z], [0.38, -1.4, ROOF + 0.14 + z]);
  // Small windows light the stair, on the north-east.
  for (w = [[2, 9.35, 1.3, 0.4], [3, 13.2, 1.1, 0.4], [3, 17.85, 0.55, 0.2]]) rotate(90) translate([0, -ROUND[w[0]] * 0.99, w[1]]) {
    material("leaded-panes") slab(0.2, 0.02) arch("pointed", w[3], w[2], w[3] * 0.8);
    if (w[3] > 0.3) material(COPING) { translate([0, 0, w[2] - 0.32]) slab(0.2, 0.08) head_band(w[3] + 0.06, 0.35, 0.08, 0.1); box([-0.28, -0.06, -0.08], [0.28, 0.1, 0]); }
  }
}

// A row of small arches on brackets carries each parapet.
ARCHES = [for (i = [0 : 7]) -2.42 + 0.72 * i];
module arcade() difference() {
  material(BRICK) for (a = [0 : 90 : 270]) rotate(a) box([-PARAPET, -PARAPET, 17.14], [PARAPET, -HALF[3] + 0.1, 17.8]);
  material(BACK) sides([0 : 90 : 270]) for (x = ARCHES) translate([x, -HALF[3] - 0.005, 17]) slab(0, 1) arch("pointed", 0.5, 0.64, 0.34);
}
arcade();
// A ring of brighter bricks on edge round each, which catches the light.
material(ARCH) sides([0 : 90 : 270]) for (x = ARCHES) translate([x, -PARAPET, 17.3]) slab(0.05, 0.025) difference() { arch("pointed", 0.71, 0.455, 0.455); arch("pointed", 0.5, 0.34, 0.34); }
material(TRIM) for (a = [0 : 90 : 270]) rotate(a) {
  box([-PARAPET - 0.04, -PARAPET - 0.04, 17.76], [PARAPET + 0.04, -2.6, 17.84]);
  box([-PARAPET - 0.02, -PARAPET - 0.02, 17.84], [PARAPET + 0.02, -2.6, 17.93]);
  for (x = ARCHES) translate([x + 0.36, 0, 0]) hull() { box([-0.11, -PARAPET - 0.02, 17.13], [0.11, -HALF[3], 17.22]); box([-0.08, -HALF[3] - 0.04, 16.98], [0.08, -HALF[3], 17.05]); }
}
// The parapets: brick, with grey stone round the top of every merlon and along the gaps.
module merlon(from, to, left = true, right = true) {
  material(COPING) { box([from, -PARAPET, SILL], [to, -PARAPET + 0.36, TOP - 0.07]); box([from - 0.03, -PARAPET - 0.04, TOP - 0.09], [to + 0.03, -PARAPET + 0.4, TOP]); }
  material(BRICK) box([from + (left ? 0.19 : -0.005), -PARAPET - 0.015, SILL - 0.1], [to - (right ? 0.19 : -0.005), -PARAPET + 0.3, TOP - 0.16]);
}
module parapet(merlons) {
  material(BRICK) box([-PARAPET, -PARAPET, 17.9], [PARAPET, -PARAPET + 0.36, SILL - 0.07]);
  material(COPING) box([-PARAPET, -PARAPET - 0.03, SILL - 0.09], [PARAPET, -PARAPET + 0.39, SILL]);
  for (m = merlons) merlon(m[0], m[1], m[0] > -3, m[1] < 3);
}
ROW = [for (i = [0 : 4]) [-PARAPET + 1.22 * i, -PARAPET + 1.22 * i + 0.76]];
parapet(ROW);
rotate(90) parapet([for (m = ROW) if (m[0] < 1.5) [-m[1], -m[0]]]);
rotate(180) parapet(ROW);
rotate(270) parapet([for (i = [0 : 4]) [-PARAPET + 1.345 * i, -PARAPET + 1.345 * i + 0.76]]);
material("lead") {
  box([-2.8, -2.8, 17.5], [2.8, 2.8, ROOF]);
  sides([0 : 90 : 270]) rotate([90, 0, 90]) translate([0, 0, -2.5]) linear_extrude(5) polygon([[-PARAPET + 0.3, 18.5], [-PARAPET + 0.3, 18.7], [-PARAPET + 0.75, 18.32], [-PARAPET + 0.75, 18.25]]);
}
material("smooth-buff-stone") sides([0 : 90 : 270]) box([-2.5, -PARAPET + 0.3, 17.6], [2.5, -PARAPET + 0.66, 18.3]);

// The raised pier at the east corner, on stepped brick brackets.
translate([2.75, -2.75, 0]) {
  for (i = [0 : 6]) material(i % 2 == 0 ? TRIM : BRICK) box([-0.12 - 0.05 * i, -0.13 - 0.05 * i, 16.5 + 0.18 * i], [0.13 + 0.05 * i, 0.12 + 0.05 * i, 16.7 + 0.18 * i]);
  difference() {
    material("worn-brick") box([-0.47, -0.47, 17.7], [0.47, 0.47, 19.75]);
    material("black-boards") for (a = [0, 90]) rotate(a) box([-0.06, -0.6, 19.18], [0.06, -0.37, 19.46]);
  }
  material(TRIM) box([-0.5, -0.5, 17.76], [0.5, 0.5, 17.9]);
  material(COPING) box([-0.5, -0.5, 19.72], [0.5, 0.5, 19.94]);
}

// The crown of the turret, with ten merlons and eighteen small arches, and its six-sided slated cap with broad lead on the hips.
module ring(r1, r2, low, high) translate([0, 0, low]) difference() { cylinder(r = r2, h = high - low, $fn = 36); translate([0, 0, -1]) cylinder(r = r1, h = 9, $fn = 36); }
at_stair() {
  difference() {
    material(BRICK) ring(1.45, CROWN, 19.98, 20.98);
    material(BACK) for (a = [0 : 20 : 340]) rotate(a) translate([0, -ROUND[3] - 0.005, 19.9]) slab(0, 1) arch("pointed", 0.38, 0.56, 0.3);
  }
  material(ARCH) for (a = [0 : 20 : 340]) rotate(a) translate([0, -CROWN + 0.01, 20.14]) slab(0.06, 0.025) difference() { arch("pointed", 0.55, 0.42, 0.42); arch("pointed", 0.38, 0.32, 0.32); }
  material(TRIM) { ring(1.5, CROWN + 0.04, 20.58, 20.68); for (a = [10 : 20 : 350]) rotate(a) hull() { box([-0.1, -CROWN - 0.01, 19.98], [0.1, -1.5, 20.06]); box([-0.06, -ROUND[3] - 0.03, 19.82], [0.06, -1.5, 19.9]); } }
  material(COPING) ring(CROWN - 0.34, CROWN + 0.03, 20.96, 21.05);
  for (a = [-42 : 36 : 300]) rotate(a) {
    material(COPING) { box([-0.31, -CROWN - 0.01, 21], [0.31, -CROWN + 0.3, 21.63]); box([-0.34, -CROWN - 0.05, 21.6], [0.34, -CROWN + 0.33, 21.7]); }
    material(BRICK) box([-0.18, -CROWN - 0.03, 20.9], [0.18, -CROWN + 0.2, 21.54]);
  }
  material("lead") translate([0, 0, 20.4]) cylinder(r = 1.6, h = 0.58, $fn = 28);
  rotate(30) {
    material("slate") translate([0, 0, 20.9]) cylinder(r1 = 1.36, r2 = 0.24, h = 3.2, $fn = 6);
    material("lead") for (a = [0 : 60 : 300]) rotate(a) bar([1.35, 0, 20.9], [0.23, 0, 24.1], 0.13);
  }
  material("lead") turned([[0.28, 24], [0.28, 24.06], [0.16, 24.12], [0.27, 24.2], [0.31, 24.33], [0.34, 24.36], [0.31, 24.4], [0.25, 24.55], [0.12, 24.66], [0.05, 24.72], [0.11, 24.78], [0.14, 24.88], [0.11, 24.98], [0.05, 25.05], [0.025, 25.55]], 14);
  // The weathervane: a gilded pennon with two tails, and an arrow.
  material("gilding") {
    translate([0, 0, 25.5]) cylinder(r = 0.018, h = 0.55, $fn = 6);
    translate([0, 0, 25.52]) sphere(r = 0.045, $fn = 8);
    translate([0, 0.01, 0]) rotate([90, 0, 0]) linear_extrude(0.02) polygon([[0, 25.62], [0, 25.84], [-0.3, 25.84], [-0.55, 25.8], [-0.8, 25.82], [-0.55, 25.75], [-0.32, 25.73], [-0.55, 25.67], [-0.8, 25.63], [-0.55, 25.62], [-0.3, 25.62]]);
  }
  material("black-iron") {
    bar([0, 0, 25.72], [0.66, 0, 25.72], 0.022);
    for (s = [-1, 1]) bar([0, 0, 25.72 + s * 0.1], [0.45, 0, 25.72], 0.014);
    translate([0.62, 0, 25.72]) rotate([0, 90, 0]) cylinder(r1 = 0.05, r2 = 0, h = 0.16, $fn = 6);
  }
}
// The lightning conductors.
material("iron") { for (i = [0 : 3]) box([-1.97, -HALF[i] - 0.03, levels[i]], [-1.945, -HALF[i], levels[i + 1]]); }
