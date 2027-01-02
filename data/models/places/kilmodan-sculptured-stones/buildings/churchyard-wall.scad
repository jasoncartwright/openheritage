// The churchyard at Kilmodan: its wall, its gate, two plots with iron railings, and the gravestones that can be placed. Lengths are in
// metres. Zero is the south-west corner of the church, and x runs along the front of the church, so the axes are the church's own.
// The line of the wall is OpenStreetMap's, moved out by 1.3 m behind the church, where a photograph shows a gap, and the ground is the map's. No laser survey covers it. Gravestones stand where five
// photographs show them: each camera was placed from the church, whose size is known, and the foot of each stone was followed down to the ground.
// That is good to about a metre close to the church, and to two or three at 30 m.

use <openheritage-1.scad>

// Each point of the wall: x, y, the ground there and how high the wall is, which is judged by eye
FIRST = [[-23.14, -39.53, -0.80, 1.15], [-22.62, -30.80, -0.69, 1.15], [-22.11, -22.08, -0.50, 1.15], [-21.60, -13.35, -0.40, 1.15], [-21.09, -4.63, -0.30, 1.35], [-20.58, 4.10, -0.30, 1.35], [-20.07, 12.82, -0.20, 1.35], [-9.46, 13.13, -0.17, 1.35], [1.15, 14.73, -0.09, 1.35], [9.79, 15.00, -0.00, 1.35], [18.43, 15.28, 0.10, 1.35], [27.07, 14.25, 0.17, 1.35], [36.81, 14.54, 0.23, 1.35], [46.55, 14.82, 0.31, 1.35], [56.29, 15.11, 0.40, 1.35], [55.15, 7.33, 0.48, 1.35]];
SECOND = [[54.69, 4.14, 0.50, 1.35], [53.43, -4.04, 0.48, 1.35], [52.18, -12.22, 0.42, 1.15], [58.96, -13.54, 0.55, 1.15], [57.30, -22.11, 0.50, 1.15], [55.64, -30.68, 0.41, 1.15], [53.98, -39.26, 0.40, 1.15],
  [42.06, -40.43, 0.20, 1.15], [30.33, -41.82, -0.00, 1.15], [23.48, -37.49, -0.03, 1.15], [16.62, -33.16, -0.10, 1.15], [9.77, -28.84, -0.18, 1.15], [1.47, -31.53, -0.30, 1.15], [-6.83, -34.23, -0.50, 1.15],
  [-14.98, -36.88, -0.60, 1.15], [-23.14, -39.53, -0.80, 1.15]];
THICK = 0.5;

// Gravestones: x, y, the ground, the height, and what it is: 0 a slab, 1 a pillar with a cap, 2 a cross, 3 an obelisk
STONES = [[2.93, -19.03, -0.2, 2.3, 0], [3.26, -14.15, -0.1, 1.29, 0], [7.15, -15.18, -0.1, 2.23, 0], [10.06, -15.39, -0.08, 1.62, 0], [10.52, -16.87, -0.06, 2.72, 1], [11.17, -19.96, -0.1, 3.0, 1], [-1.37, -5.69, -0.1, 2.72, 1],
  [-7.33, -1.33, -0.15, 3.0, 3], [-5.97, -0.68, -0.1, 1.95, 0], [-5.58, 1.65, -0.1, 1.6, 0], [3.02, -2.99, -0.06, 2.1, 0], [10.46, -2.61, -0.0, 2.25, 0], [11.42, -6.38, -0.0, 1.67, 0], [16.91, -1.24, 0.1, 2.91, 2],
  [20.4, -3.78, 0.1, 3.0, 3], [1.7, -7.0, -0.1, 2.67, 2], [6.99, -4.93, -0.0, 2.46, 0], [13.21, -0.82, 0.07, 1.78, 0], [19.3, -2.38, 0.1, 2.97, 1], [15.28, -9.17, 0.06, 2.38, 0], [-1.56, -20.57, -0.26, 1.19, 0],
  [-12.89, -18.23, -0.4, 1.22, 0], [-10.18, -0.61, -0.2, 2.7, 1], [-9.94, -2.94, -0.2, 1.96, 0], [-4.64, 10.75, -0.1, 1.84, 0], [-5.27, 3.39, -0.1, 0.84, 0], [-2.32, 4.93, -0.1, 2.0, 0],
  [-0.92, 2.65, -0.1, 3.0, 3], [-5.92, -4.61, -0.19, 1.45, 0], [-10.69, -7.64, -0.21, 1.21, 0], [23.82, -0.41, 0.19, 2.22, 0], [19.61, -6.92, 0.1, 2.74, 1], [23.79, -5.22, 0.17, 1.44, 0], [20.49, -1.23, 0.1, 1.07, 0],
  [26.33, -1.95, 0.2, 0.89, 0], [29.39, -4.55, 0.2, 0.73, 0], [29.42, -3.02, 0.2, 2.25, 0], [28.67, 0.64, 0.2, 1.28, 0], [20.5, 4.89, 0.1, 1.83, 0], [18.94, 8.15, 0.1, 1.24, 0], [32.18, -8.25, 0.2, 3.0, 1],
  [27.61, -9.27, 0.2, 2.25, 0], [31.43, -5.13, 0.2, 2.16, 0], [23.78, -3.18, 0.2, 2.38, 0], [22.22, -6.05, 0.11, 2.51, 0], [33.05, -1.28, 0.25, 2.05, 0], [30.8, -0.58, 0.2, 0.5, 0], [26.89, 5.58, 0.2, 2.31, 0],
  [32.87, 7.69, 0.2, 3.0, 2], [32.68, 9.36, 0.2, 2.19, 0]];

module rough(line, seed) {
  // Rubble, with a row of upright stones along the top
  material("lichened-stone") for (i = [0 : len(line) - 2]) hull() for (p = [line[i], line[i + 1]]) translate([p[0], p[1], p[2] - 0.6]) cylinder(d1 = THICK + 0.12, d2 = THICK, h = p[3] + 0.4, $fn = 6);
  material("dark-rubble") for (i = [0 : len(line) - 2]) let (a = line[i], b = line[i + 1], long = norm([b[0] - a[0], b[1] - a[1]]), n = round(long / 0.42), r = rands(0, 1, n * 2 + 2, seed + i))
    for (k = [0 : n - 1]) let (p = a + (b - a) * (k + 0.5) / n) translate([p[0], p[1], p[2] + p[3] - 0.22]) rotate([0, 0, atan2(b[1] - a[1], b[0] - a[0])])
      translate([-0.17, -THICK / 2, 0]) cube([0.28 + 0.1 * r[2 * k + 1], THICK, 0.13 + 0.11 * r[2 * k]]);
}
rough(FIRST, 3);
rough(SECOND, 70);

// The gate, which the path comes in by: two piers and two iron leaves, by eye
GATE = [FIRST[len(FIRST) - 1], SECOND[0]];
material("lichened-stone") for (p = GATE) translate([p[0], p[1], p[2]]) { box([-0.32, -0.32, -0.5], [0.32, 0.32, 1.75]); box([-0.38, -0.38, 1.7], [0.38, 0.38, 1.85]); }
translate([GATE[0][0], GATE[0][1], GATE[0][2]]) let (d = GATE[1] - GATE[0], long = norm([d[0], d[1]])) rotate(atan2(d[1], d[0])) material("black-iron") {
  for (z = [0.15, 0.85, 1.4]) box([0.3, -0.02, z], [long - 0.3, 0.02, z + 0.04]);
  for (x = [0.34 : 0.13 : long - 0.3]) box([x, -0.01, 0.08], [x + 0.022, 0.01, 1.62 + 0.14 * cos((x - long / 2) * 100)]);
}

module round_top(w, h, t) rotate([90, 0, 90]) translate([0, 0, -t / 2]) linear_extrude(t) union() { translate([-w / 2, -0.5]) square([w, h - w / 2 + 0.5]); translate([0, h - w / 2]) circle(d = w, $fn = 18); }
module shouldered(w, h, t) rotate([90, 0, 90]) translate([0, 0, -t / 2]) linear_extrude(t) union() { translate([-w / 2, -0.5]) square([w, h - 0.2 + 0.5]); translate([0, h - 0.2]) scale([1, 0.2 / (w * 0.34)]) circle(d = w * 0.68, $fn = 16); }
// A slab, whose face looks along x
module slab_stone(high, n) let (r = rands(0, 1, 4, n * 7 + 5), w = min(0.85, 0.45 + high * 0.15 + 0.12 * r[0]), foot = high > 1.5 ? 0.28 : 0, stone = ["lichened-stone", "gravestone", "carved-grey-stone", "gravestone", "carved-red-sandstone"][floor(r[1] * 4.99)])
  material(stone) rotate([0, 4 * r[2] - 2, 0]) {
    if (r[3] > 0.45) round_top(w, high, 0.15); else shouldered(w, high, 0.15);
    if (foot > 0) { box([-0.2, -w / 2 - 0.13, -0.4], [0.2, w / 2 + 0.13, foot]); }
  }
// A pillar on a plinth, with a cornice and a stepped cap
module pillar(high, stone = "stained-grey-stone") let (k = high / 2.7) material(stone) scale([k, k, k]) {
  box([-0.55, -0.55, -0.4], [0.55, 0.55, 0.3]);
  box([-0.47, -0.47, 0.28], [0.47, 0.47, 0.42]);
  hull() { box([-0.4, -0.4, 0.4], [0.4, 0.4, 0.45]); box([-0.35, -0.35, 2.0], [0.35, 0.35, 2.05]); }
  hull() { box([-0.38, -0.38, 2.0], [0.38, 0.38, 2.05]); box([-0.53, -0.53, 2.12], [0.53, 0.53, 2.2]); }
  hull() { box([-0.48, -0.48, 2.2], [0.48, 0.48, 2.22]); box([-0.2, -0.2, 2.42], [0.2, 0.2, 2.45]); }
  translate([0, 0, 2.43]) turned([[0.08, 0], [0.14, 0.08], [0.11, 0.2], [0.02, 0.27]], 10);
}
module cross(high) material("lichened-stone") let (k = high / 2.6) scale([k, k, k]) {
  hull() { box([-0.38, -0.45, -0.4], [0.38, 0.45, 0.1]); box([-0.24, -0.3, 0.68], [0.24, 0.3, 0.72]); }
  hull() { box([-0.12, -0.19, 0.68], [0.12, 0.19, 0.7]); box([-0.1, -0.13, 1.9], [0.1, 0.13, 1.92]); }
  box([-0.1, -0.14, 1.9], [0.1, 0.14, 2.6]);
  box([-0.1, -0.36, 2.02], [0.1, 0.36, 2.28]);
}
module obelisk(high) material("gravestone") {
  box([-0.42, -0.42, -0.4], [0.42, 0.42, 0.3]);
  box([-0.33, -0.33, 0.28], [0.33, 0.33, 0.75]);
  hull() { box([-0.25, -0.25, 0.74], [0.25, 0.25, 0.76]); box([-0.14, -0.14, high - 0.25], [0.14, 0.14, high - 0.23]); translate([0, 0, high - 0.02]) cube(0.02, center = true); }
}
for (i = [0 : len(STONES) - 1]) let (g = STONES[i]) translate([g[0], g[1], g[2]]) if (g[4] == 0) slab_stone(g[3], i); else if (g[4] == 1) pillar(g[3]); else if (g[4] == 2) cross(g[3]); else obelisk(g[3]);

// Rusty iron railings round a plot, from corner to corner
module railings(a, b) let (d = b - a, long = norm([d[0], d[1]]), n = round(long / 0.16)) translate(a) rotate(atan2(d[1], d[0])) multmatrix([[1, 0, 0, 0], [0, 1, 0, 0], [d[2] / long, 0, 1, 0]]) material("maroon-paint") {
  for (z = [0.16, 0.9]) box([0, -0.02, z], [long, 0.02, z + 0.03]);
  for (i = [0 : n]) let (x = i * long / n, post = i % 12 == 0) box([x - (post ? 0.025 : 0.009), -(post ? 0.025 : 0.009), -0.2], [x + (post ? 0.025 : 0.009), post ? 0.025 : 0.009, post ? 1.22 : 1.06]);
}
module plot(x0, x1, y0, y1, z) for (e = [[[x0, y0], [x1, y0], 0, 1], [[x1, y0], [x1, y1], 1, 2], [[x1, y1], [x0, y1], 2, 3], [[x0, y1], [x0, y0], 3, 0]])
  railings([e[0][0], e[0][1], z[e[2]]], [e[1][0], e[1][1], z[e[3]]]);
// The plot by the path to the stones, with its four pillars in a row
plot(-12.3, -8.8, -18.2, -10, [-0.39, -0.3, -0.22, -0.3]);
for (i = [0 : 3]) translate([-11.3, -17 + i * 1.5, -0.3]) pillar(3.1, "lichened-stone");
// The plot at the south-east corner of the church
plot(14.6, 18, -6, -1.6, [0.06, 0.1, 0.1, 0.1]);
translate([15.9, -3.8, 0.1]) pillar(2.7, "carved-red-sandstone");
// The tall pillar with an urn, in front of the stones
translate([-10.7, -27.2, -0.45]) {
  pillar(2.35);
  material("gravestone") translate([0, 0, 2.2]) turned([[0.14, 0], [0.06, 0.1], [0.17, 0.3], [0.19, 0.48], [0.1, 0.6], [0.14, 0.66], [0.04, 0.74]], 14);
}
