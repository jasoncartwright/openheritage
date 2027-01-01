// The banks on both sides of the Ruined Arch, and the path to it. Lengths are in metres, with the same zero and axes as ruined-arch.scad.
// They are a file of their own because the map keeps its ground low round the arch, and would do so round these too.

use <openheritage-1.scad>

COURT = -8.7;
NORTH = 3.4;
HALF = 3.4;

// The banks. The ground of the map is kept low round the arch (`holds_ground`), so its two sides are drawn here, from heights in the laser
// points, and its outer edges run just under that ground. `heights` has a row for each of `ys`, with one for each of `xs`.
module ground(xs, ys, heights, foot = -0.6) {
  n = len(xs);
  m = len(ys);
  function k(i, j, low) = (low ? n * m : 0) + j * n + i;
  rim = concat([for (i = [0 : n - 1]) [i, 0]], [for (j = [1 : m - 1]) [n - 1, j]], [for (i = [n - 2 : -1 : 0]) [i, m - 1]], [for (j = [m - 2 : -1 : 1]) [0, j]]);
  polyhedron(
    concat([for (j = [0 : m - 1], i = [0 : n - 1]) [xs[i], ys[j], heights[j][i]]], [for (j = [0 : m - 1], i = [0 : n - 1]) [xs[i], ys[j], foot]]),
    concat(
      [for (j = [0 : m - 2], i = [0 : n - 2]) each [[k(i, j + 1), k(i + 1, j + 1), k(i + 1, j)], [k(i, j + 1), k(i + 1, j), k(i, j)]]],
      [for (j = [0 : m - 2], i = [0 : n - 2]) each [[k(i, j, true), k(i + 1, j, true), k(i + 1, j + 1, true)], [k(i, j, true), k(i + 1, j + 1, true), k(i, j + 1, true)]]],
      [for (e = [0 : len(rim) - 1]) let (a = rim[e], b = rim[(e + 1) % len(rim)])
        each [[k(a[0], a[1]), k(b[0], b[1]), k(b[0], b[1], true)], [k(a[0], a[1]), k(b[0], b[1], true), k(a[0], a[1], true)]]]));
}
YS = [-8.7, -7.8, -6, -4, -3.3, -2, 0, 2, 3.4];
function some(list, from) = [for (i = [from : len(list) - 1]) list[i]];
material("yew-hedge") {  // ivy and bushes cover them
  ground([-13.0, -10.5, -8.5, -7.2, -5.8, -4.7], [-12.5, -10.6, -8.7, -7.8, -6, -4, -3.3, -2, 0, 2, 3.4], [[2.29, 2.21, 1.89, 1.55, 1.11, 0.74], [2.65, 2.57, 2.31, 2.12, 1.91, 0.96], [2.73, 2.73, 2.2, 2.5, 2.5, 2.5], [2.84, 2.84, 2.5, 3.1, 3.1, 3.0], [3.16, 3.16, 2.9, 3.4, 3.4, 3.3], [3.39, 3.4, 3.4, 3.9, 3.8, 3.7], [3.44, 3.47, 3.5, 4.0, 4.0, 3.9], [3.53, 3.61, 3.7, 4.2, 4.4, 4.5], [3.55, 3.63, 3.7, 4.2, 4.5, 4.6], [3.51, 3.51, 3.3, 3.8, 4.2, 4.3], [3.46, 3.46, 2.9, 3.4, 3.3, 3.2]]);
  ground([4.7, 5.8, 7.2, 8.5, 10.5, 13.0], [-12.5, -10.6, -8.7, -7.8, -6, -4, -3.3, -2, 0, 2, 3.4], [[0.81, 1.02, 1.25, 1.51, 1.88, 2.05], [0.94, 1.86, 1.97, 1.96, 2.14, 2.16], [2.5, 2.5, 2.5, 2.2, 2.03, 1.87], [2.9, 3.0, 3.0, 2.6, 2.2, 1.8], [3.2, 3.3, 3.4, 2.9, 2.33, 1.77], [3.7, 3.8, 3.9, 3.4, 2.66, 1.92], [3.9, 4.0, 4.0, 3.5, 2.73, 1.97], [4.5, 4.3, 4.2, 3.7, 2.86, 2.02], [4.6, 4.3, 4.1, 3.6, 2.84, 2.07], [4.3, 3.9, 3.6, 3.1, 2.54, 1.98], [3.3, 3.2, 3.1, 2.6, 2.26, 1.91]]);
  // over the thick walls of the court, and up to the ends of the arch
  ground([-4.75, -3.85], [-8.68, -7.8, -6, -4, -3.3], [[2.5, 2.5], [3.0, 2.8], [3.3, 2.9], [3.7, 3.4], [3.9, 3.7]], foot = 2.5);
  ground([3.85, 4.75], [-8.68, -7.8, -6, -4, -3.3], [[2.5, 2.5], [2.8, 2.9], [3.1, 3.2], [3.6, 3.7], [3.8, 3.9]], foot = 2.5);
  ground([-4.75, -3.35], some(YS, 4), [[3.9, 3.9], [4.5, 4.6], [4.6, 4.65], [4.3, 4.3], [3.2, 3.2]]);
  ground([3.35, 4.75], some(YS, 4), [[3.9, 3.9], [4.55, 4.5], [4.65, 4.6], [4.3, 4.3], [3.3, 3.3]]);
  ground([-11.7, -9.2, -7.2, -6, -4.9, -4, -3.55], [3.35, 5, 7, 9, 11.2], [[3.56, 3.56, 3.3, 3.45, 3.3, 3.2, 3.1], [3.5, 3.5, 3.0, 3.35, 3.05, 2.4, 2.15], [3.23, 3.23, 2.7, 3.1, 2.9, 2.3, 1.7], [3.0, 3.0, 2.2, 2.4, 2.2, 1.7, 1.1], [2.75, 2.5, 1.92, 1.5, 1.05, 0.68, 0.48]]);
  ground([3.55, 4.1, 5.5, 7.2, 9.2, 11.7], [3.35, 4.6, 6, 7.6, 9.8], [[3.2, 3.2, 3.0, 2.8, 2.42, 2.04], [2.5, 2.6, 2.7, 2.5, 2.22, 1.94], [0.8, 0.9, 1.4, 1.6, 1.86, 1.86], [0.1, 0.3, 0.7, 0.6, 1.79, 1.79], [0.12, 0.29, 0.64, 1.22, 1.61, 1.76]]);
}
// Rough rockwork that holds the banks on the north
ROCK = "stained-rubble";
material(ROCK) {
  ground([-3.7, -3.45, -3.1, -2.95], [3.3, 4, 5, 6, 7, 9], [[3.25, 3.1, 1.6, 0], [2.9, 2.6, 1.5, 0], [2.4, 2.1, 1.1, 0], [2.3, 1.8, 1.0, 0], [1.9, 1.6, 0.9, 0], [1.3, 1.0, 0.5, 0]]);
  ground([2.95, 3.15, 3.45, 3.7], [3.3, 4, 5, 6, 7.5], [[0, 1.7, 3.2, 3.3], [0, 1.5, 2.8, 3.0], [0, 1.0, 1.9, 2.1], [0, 0.5, 0.8, 0.9], [0, 0.2, 0.25, 0.2]]);
}

// The path on both sides of the arch, run down to the ground of the map
material("pale-tarmac") {
  hull() { box([-HALF, NORTH + 0.28, -0.3], [HALF, NORTH + 0.38, 0.05]); box([-2.7, 9, -0.3], [2.7, 9.1, 0.09]); }
  hull() { box([-2.7, 9, -0.3], [2.7, 9.1, 0.09]); box([-2.4, 11.9, -0.4], [2.4, 12, -0.05]); }
  hull() { box([-2.6, COURT - 3, -0.5], [2.6, COURT - 2.9, -0.2]); box([-HALF, COURT - 0.1, -0.3], [HALF, COURT + 0.02, -0.02]); }
}
