// The Sackler Crossing. Lengths are in metres, and zero is the lake, 4.1 m above sea level. x is east and y is north.
// The curve is from OpenStreetMap, smoothed, and then moved 0.35 m to where the laser saw the tops of the uprights. The laser
// also gives the height of the deck, 0.5 m over the water, and that of the uprights.

use <openheritage-1.scad>

DECK = 0.5;
TOP = 1.5;
HALF = 1.5;
SHIFT = 0.35;
GAP = 0.16;      // between the uprights. About 990 of them, counted by others, over 70 m on both sides give 0.14
LINE = [[-8.96, 32.28], [-7.75, 30.60], [-6.65, 28.89], [-5.64, 27.14], [-4.72, 25.37], [-3.89, 23.56], [-3.13, 21.73], [-2.44, 19.88], [-1.82, 18.00], [-1.26, 16.10], [-0.74, 14.19], [-0.28, 12.26], [0.15, 10.31], [0.55, 8.36], [0.91, 6.39], [1.26, 4.42], [1.60, 2.45], [1.92, 0.47], [2.25, -1.51], [2.58, -3.49], [2.92, -5.46], [3.28, -7.43], [3.66, -9.39], [4.07, -11.33], [4.52, -13.27], [5.01, -15.19], [5.56, -17.09], [6.15, -18.98], [6.81, -20.84], [7.54, -22.68], [8.34, -24.49], [9.22, -26.28], [10.19, -28.04], [11.25, -29.76], [12.41, -31.45], [13.68, -33.10]];

N = len(LINE);
function unit(v) = v / norm(v);
function way(i) = unit(LINE[min(N - 1, i + 1)] - LINE[max(0, i - 1)]);
function left(i) = [-way(i)[1], way(i)[0]];
function edge(i, off) = LINE[i] + left(i) * (SHIFT + off);

module ribbon(a, b, z, h) translate([0, 0, z]) linear_extrude(h) polygon(concat([for (i = [0 : N - 1]) edge(i, a)], [for (i = [N - 1 : -1 : 0]) edge(i, b)]));

material("worn-flagstone") ribbon(-HALF, HALF, DECK - 0.12, 0.12);
material("dark-bronze") {
  for (s = [-1, 1]) ribbon(s * (HALF + 0.05) - 0.06, s * (HALF + 0.05) + 0.06, DECK - 0.32, 0.3);
  // what carries it, mostly in shadow
  for (i = [2 : 5 : N - 2], s = [-1, 1]) translate(concat(edge(i, s * 0.9), -1.5)) cylinder(r = 0.16, h = DECK + 1.3, $fn = 8);
  for (i = [2 : 5 : N - 2]) translate(concat(edge(i, 0), DECK - 0.3)) rotate(atan2(left(i)[1], left(i)[0])) cube([2 * HALF, 0.25, 0.3], center = true);
}
// dark gaps between the planks of the deck
material("shadow") for (i = [0 : N - 2], k = [0 : 2]) let (a = edge(i, 0) + (edge(i + 1, 0) - edge(i, 0)) * k / 3) translate(concat(a, DECK + 0.003)) rotate(atan2(left(i)[1], left(i)[0])) cube([2 * HALF, 0.025, 0.01], center = true);
// The uprights are flat bars of bronze set edge on, so they close up when seen along the bridge and open when seen across it
module upright() translate([-0.02, -0.055, DECK - 0.25]) cube([0.04, 0.11, TOP - DECK + 0.25]);
material("brown-bronze") for (i = [0 : N - 2], s = [-1, 1]) let (a = edge(i, s * (HALF + 0.06)), b = edge(i + 1, s * (HALF + 0.06)), d = b - a, n = round(norm(d) / GAP))
  for (k = [0 : n - 1]) translate(concat(a + d * k / n, 0)) rotate(atan2(d[1], d[0])) upright();
