// The two flagged paths through the churchyard. Zero is the same as the gravestones'.
// Their lines are where the laser survey is dark, because grass is bright in it, and the heights are its ground. How the flags lie is
// from Commons 136094695, 136094653 and 139485572: uneven rows about 0.75 m long, with grass in the joints

use <openheritage-1.scad>

SOUTH = [[-12.30, -22.70, 1.42], [-10.85, -22.37, 1.59], [-9.40, -22.04, 1.65], [-7.93, -21.79, 1.68], [-6.47, -21.54, 1.70], [-5.02, -21.21, 1.71],
  [-3.57, -20.87, 1.71], [-2.15, -20.44, 1.71], [-0.72, -20.00, 1.70], [0.68, -19.53, 1.70], [2.09, -19.04, 1.69], [3.52, -18.62, 1.70],
  [4.95, -18.22, 1.69], [6.36, -17.76, 1.65], [7.76, -17.26, 1.63], [9.16, -16.74, 1.62], [10.55, -16.21, 1.61], [11.95, -15.73, 1.60],
  [13.37, -15.27, 1.58], [14.79, -14.82, 1.56], [16.21, -14.38, 1.56], [17.62, -13.92, 1.55], [19.03, -13.43, 1.54], [20.43, -12.94, 1.54],
  [21.83, -12.44, 1.53], [23.23, -11.95, 1.51], [24.64, -11.46, 1.48], [26.04, -10.97, 1.44], [27.45, -10.47, 1.41], [28.86, -10.00, 1.37],
  [30.28, -9.56, 1.32], [31.67, -9.05, 1.26], [33.04, -8.47, 1.21], [34.40, -7.86, 1.16], [35.74, -7.21, 1.13], [37.01, -6.46, 1.09],
  [38.15, -5.51, 1.03], [39.21, -4.48, 0.98], [40.05, -3.25, 0.90], [40.87, -2.01, 0.82], [41.61, -0.72, 0.75], [42.32, 0.58, 0.69],
  [42.91, 1.95, 0.61], [43.49, 3.32, 0.54], [44.08, 4.68, 0.47], [44.67, 6.05, 0.42], [45.30, 7.40, 0.37], [45.92, 8.75, 0.31],
  [46.51, 10.11, 0.26], [47.09, 11.48, 0.21], [47.70, 12.84, 0.17], [48.30, 14.20, 0.12]];
NORTH = [[8.00, 15.21, 0.15], [9.49, 15.08, 0.22], [10.97, 14.94, 0.28], [12.46, 14.85, 0.32], [13.94, 14.85, 0.35], [15.39, 14.49, 0.43],
  [16.82, 14.11, 0.46], [18.24, 13.66, 0.48], [19.65, 13.17, 0.49], [20.95, 12.44, 0.50], [22.19, 11.62, 0.50], [23.43, 10.81, 0.51],
  [24.69, 10.01, 0.53], [26.02, 9.33, 0.54], [27.37, 8.71, 0.56], [28.73, 8.11, 0.57], [30.10, 7.52, 0.57], [31.52, 7.08, 0.56],
  [32.96, 6.69, 0.56], [34.39, 6.28, 0.57], [35.81, 5.85, 0.57], [37.22, 5.37, 0.57], [38.61, 4.84, 0.56], [40.01, 4.33, 0.56],
  [41.41, 3.83, 0.55], [42.83, 3.36, 0.54], [44.24, 2.89, 0.56], [45.65, 2.42, 0.62], [47.05, 1.91, 0.70], [48.44, 1.37, 0.78],
  [49.83, 0.83, 0.85], [51.23, 0.34, 0.89], [52.66, -0.09, 0.92], [54.09, -0.49, 0.94], [55.53, -0.88, 0.95], [56.96, -1.27, 0.96],
  [58.40, -1.66, 0.98], [59.82, -2.11, 1.01], [61.22, -2.62, 1.03], [62.62, -3.13, 1.05], [64.02, -3.61, 1.07], [65.44, -4.09, 1.09],
  [66.84, -4.58, 1.13], [68.24, -5.08, 1.16], [69.66, -5.54, 1.17], [71.08, -5.97, 1.20], [72.51, -6.39, 1.25], [73.95, -6.79, 1.28]];
HALF = 0.74;   // half the width of a path
UP = 0.06;     // how far the flags stand above the survey's ground

function way(l, i) = let (a = l[max(0, i - 1)], b = l[min(len(l) - 1, i + 1)], d = [b[0] - a[0], b[1] - a[1]]) d / norm(d);
// A point beside the middle of the path: `i` counts the points of the line, and `side` is metres to the left
function beside(l, i, side, up) = let (k = min(floor(i), len(l) - 2), t = i - k, m = l[k] + t * (l[k + 1] - l[k]), w = way(l, k) + t * (way(l, k + 1) - way(l, k))) [m[0] - w[1] * side, m[1] + w[0] * side, m[2] + up];
// A slab between four corners, [i, side]
module slab_of(l, c, top, thick) polyhedron(points = concat([for (p = c) beside(l, p[0], p[1], top)], [for (p = c) beside(l, p[0], p[1], top - thick)]),
  faces = [[0, 1, 2, 3], [7, 6, 5, 4], [4, 5, 1, 0], [5, 6, 2, 1], [6, 7, 3, 2], [7, 4, 0, 3]]);
// A low tuft of grass across a joint
module tuft(at, wide, turn) material("short-grass") translate([at[0], at[1], at[2] - 0.03]) rotate(turn) scale([1, 0.45, 1]) cylinder(r1 = wide, r2 = wide * 0.55, h = 0.042, $fn = 6);
// Turf that slopes from the edge of the flags down into the lawn, on one side
module shoulder(l, side) let (e = side * (HALF + 0.06), n = len(l) - 1, wide = function(i) 0.16, low = function(i) -0.14, p = concat([for (i = [0 : n]) beside(l, i, e, UP - 0.016)], [for (i = [0 : n]) beside(l, i, e + side * wide(i), low(i))], [for (i = [0 : n]) beside(l, i, e + side * wide(i), low(i) - 0.2)], [for (i = [0 : n]) beside(l, i, e, -0.55)]), m = n + 1)
  material("short-grass") polyhedron(points = p, faces = [for (f = concat([for (i = [0 : n - 1], k = [0 : 3]) let (a = k * m + i, b = ((k + 1) % 4) * m + i) each [[a, b, b + 1], [a, b + 1, a + 1]]], [[0, 3 * m, 2 * m, m], [n, m + n, 2 * m + n, 3 * m + n]])) side > 0 ? [for (i = [len(f) - 1 : -1 : 0]) f[i]] : f]);
module flagged(l, seed) {
  for (side = [-1, 1]) shoulder(l, side);
  // turf below and between the flags, nearly as high as they are
  material("short-grass") for (i = [0 : len(l) - 2]) slab_of(l, [[i, -HALF - 0.06], [i + 1, -HALF - 0.06], [i + 1, HALF + 0.06], [i, HALF + 0.06]], UP - 0.016, 0.25);
  for (row = [0 : 2 * (len(l) - 1) - 1]) let (r = rands(-1, 1, 30, seed + row), q = rands(0, 1, 30, seed + 5000 + row), next = rands(-0.06, 0.06, 2, seed + 1000 + row - row % 2)[0],
    from = row / 2 + (row % 2 == 1 ? next : 0) + 0.016, to = (row + 1) / 2 + (row % 2 == 0 ? next : 0) - 0.016,
    // two flags in most rows and three in some, whose joints step from side to side
    first = (row % 2 == 0 ? -0.2 : 0.18) + 0.14 * r[0], joints = q[1] > 0.66 ? [-HALF + 0.06 * r[2], -0.27 + 0.08 * r[3], 0.25 + 0.08 * r[4], HALF + 0.06 * r[5]] : [-HALF + 0.06 * r[2], first, HALF + 0.06 * r[5]]) {
    for (k = [0 : len(joints) - 2]) let (c = 6 + 8 * k, gap = 0.022)
      material(q[10 + k] < 0.82 ? "carved-grey-stone" : q[10 + k] < 0.9 ? "worn-flagstone" : "dark-sandstone")
        slab_of(l, [[from + 0.014 * r[c], joints[k] + gap + 0.02 * q[c + 1]], [to + 0.014 * r[c + 2], joints[k] + gap + 0.02 * q[c + 3]], [to + 0.014 * r[c + 4], joints[k + 1] - gap - 0.02 * q[c + 5]], [from + 0.014 * r[c + 6], joints[k + 1] - gap - 0.02 * q[c + 7]]], UP + 0.006 * r[k + 3], 0.05);
    // grass that has grown over some of the joints and the edges
    for (k = [0 : 2]) if (q[14 + k] < 0.6) tuft(beside(l, from - 0.016, HALF * r[20 + k], UP), 0.07 + 0.09 * q[17 + k], atan2(way(l, floor(row / 2))[1], way(l, floor(row / 2))[0]) + 90 + 12 * r[k]);
    for (k = [0 : 1]) if (q[22 + k] < 0.55) tuft(beside(l, from + 0.25 + 0.2 * r[24 + k], joints[1], UP), 0.06 + 0.08 * q[24 + k], atan2(way(l, floor(row / 2))[1], way(l, floor(row / 2))[0]) + 12 * r[k]);
    for (x = [-1, 1]) if (q[26 + x] < 0.7) tuft(beside(l, from + 0.25 + 0.2 * r[27 + x], x * (HALF + 0.03), UP), 0.1 + 0.12 * q[28 + x], atan2(way(l, floor(row / 2))[1], way(l, floor(row / 2))[0]) + 15 * r[9]);
  }
}
flagged(SOUTH, 3); flagged(NORTH, 500);
