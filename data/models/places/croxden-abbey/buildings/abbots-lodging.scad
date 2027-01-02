// The latrine, the abbot's lodging and the infirmary of Croxden Abbey, south-east of the cloister. Lengths are in metres. x runs
// east along the church, and y to the north. Heights are from 127 m above the sea, as in the cloister, and the grass here is at -2.
//
// The lines of the walls and the heights of their broken tops are from the laser points of 2022. The tall window is from a
// photograph, scaled between walls that the survey measured.

use <openheritage-1.scad>

STONE = "pink-stone";          // worn blocks of pinkish brown and grey
CORE = "old-rubble";           // the rough middle of the walls, which shows along their broken tops
TRIM = "fine-ashlar";          // the cut stones round doors and windows

// ---- Pieces ----

// A broken top: points about every half metre along `tops`, each moved up or down a little. `rough` is how far.
function at(tops, x, i = 0) = i >= len(tops) - 2 || x <= tops[i + 1][0]
  ? tops[i][1] + (tops[i + 1][1] - tops[i][1]) * max(0, min(1, (x - tops[i][0]) / (tops[i + 1][0] - tops[i][0])))
  : at(tops, x, i + 1);
function jagged(tops, rough, seed, n) = let (from = tops[0][0], long = tops[len(tops) - 1][0] - from, r = rands(-rough, rough, n + 1, seed))
  [for (i = [0 : n]) let (x = from + long * i / n) each [[max(from, x - 0.12), at(tops, x) + r[i]], if (i < n) [x + 0.12, at(tops, x) + r[i]]]];

function rise(h) = is_undef(h[4]) ? h[2] * 0.87 : h[4];

// A hole is [along, sill, width, height, rise, ring]. `rise` is the height of its pointed head, and `ring` how wide the cut
// stones round it are, half of which steps back from each face.
module hole(h, more = 0) translate([h[0], h[1]]) arch("pointed", h[2] + 2 * more, h[3] + more, max(rise(h) + more * 0.9, h[2] * 0.52 + more * 1.04), $fn = h[2] > 1.4 ? 14 : 10);

// A ruined wall on its middle line. `tops` is [distance along, height], and `blind` are arches that are only hollows, on the
// side that `s` says: 1 is on the left of the way along it, and -1 on the right.
module wall(from, to, thick, tops, holes = [], blind = [], s = 1, foot = -0.5, rough = 0.14, cap = 0.45, seed = 1) {
  long = norm(to - from);
  line = jagged(tops, rough, seed, max(1, round(long / 0.55)));
  translate(from) rotate(atan2(to[1] - from[1], to[0] - from[0])) {
    material(STONE) difference() {
      rotate([90, 0, 0]) linear_extrude(thick, center = true) difference() {
        polygon(concat([[line[0][0], foot], [line[len(line) - 1][0], foot]], [for (i = [len(line) - 1 : -1 : 0]) [line[i][0], max(foot + 0.05, line[i][1] - cap)]]));
        for (h = holes) hole(h, is_undef(h[5]) ? 0 : h[5]);
      }
      for (h = blind) translate([0, s * thick / 2, 0]) rotate([90, 0, 0]) linear_extrude(0.5, center = true) hole(h);
    }
    if (cap > 0) material(CORE) rotate([90, 0, 0]) linear_extrude(thick - 0.16, center = true) difference() {
      polygon(concat([for (p = line) [p[0], max(foot, p[1] - cap - 0.1)]], [for (i = [len(line) - 1 : -1 : 0]) line[i]]));
      for (h = holes) hole(h, is_undef(h[5]) ? 0 : h[5]);
    }
    for (h = holes) if (!is_undef(h[5])) ring(h, thick);
    for (h = blind) material(TRIM) translate([0, s * thick / 2, 0]) rotate([90, 0, 0]) linear_extrude(0.14, center = true) difference() {
      hole(h, 0.16);
      hole(h);
    }
  }
}

// The cut stones of an opening, stepping in from both faces in rolls
module ring(h, thick) {
  n = h[5] > 1.2 ? 5 : h[5] > 0.45 ? 3 : 2;
  material(TRIM) rotate([90, 0, 0]) for (i = [0 : n - 1])
    linear_extrude((thick + 0.06) * (1 - 0.72 * i / n), center = true) difference() {
      hole(h, h[5] * (1 - i / n) + 0.01);
      hole(h, h[5] * (1 - (i + 1) / n));
    }
}

// Shafts standing against a wall, with a base and a capital
module shaft(p, r, from, to) translate([p[0], p[1], 0]) material(TRIM) {
  translate([0, 0, from]) cylinder(r = r, h = to - from, $fn = 10);
  translate([0, 0, from]) cylinder(r1 = r * 1.8, r2 = r, h = 0.3, $fn = 10);
  translate([0, 0, to - 0.35]) cylinder(r1 = r, r2 = r * 1.9, h = 0.35, $fn = 10);
}

// A foundation, as a line of low stones along a path of [x, y, height of its top]
module footing(path, thick, seed = 1) for (i = [0 : len(path) - 2]) {
  a = path[i]; b = path[i + 1];
  long = norm([b[0] - a[0], b[1] - a[1]]);
  n = max(1, round(long / 0.7));
  r = rands(-1, 1, n * 3, seed + i);
  translate([a[0], a[1], 0]) rotate(atan2(b[1] - a[1], b[0] - a[0])) for (k = [0 : n - 1])
    let (z = a[2] + (b[2] - a[2]) * (k + 0.5) / n + r[k] * 0.07, w = thick * (1 + 0.22 * r[n + k]))
      material(k % 3 == 1 ? STONE : CORE) translate([long * (k + 0.5) / n, 0.08 * r[2 * n + k], z - 0.6])
        linear_extrude(0.6, scale = [0.86, 0.8]) square([long / n * 1.16, w * 1.15], center = true);
}

// A rough lump of fallen or broken wall
module lump(p, size, seed) translate(p) material(CORE) rough_stone(size, seed, taper = 0.15, slope = 0.1);
translate([-32, 66, 2]) {  // zero is in the middle of the group, on the grass

  // ---- The latrine of the monks ----
  footing([[9, -49.6, -0.4], [20, -49.6, -0.45]], 1.1, 211);
  wall([10.3, -56.8], [24, -56.8], 1.1,
    [[0, 0.1], [5.2, 0.2], [5.4, 0.9], [7.4, 1], [7.6, 1.4], [9.3, 1.3], [9.5, 0.1], [11, -0.2], [13.7, -0.7]], foot = -2.6, seed = 223);
  footing([[24, -48, -0.55], [24, -53, -0.6]], 1, 227);
  footing([[24, -57, -0.4], [24, -60, -0.45]], 1, 229);
  footing([[-2, -59, -0.9], [8, -60.3, -0.95]], 0.5, 233);

  // ---- The infirmary, as foundations ----
  footing([[36, -58, -1.5], [36.5, -53, -1.5]], 0.9, 239);
  footing([[36, -59, -1.55], [46, -65, -1.6]], 0.9, 241);
  footing([[38, -51, -1.5], [53, -55, -1.6]], 0.9, 251);
  footing([[52, -55, -1.6], [52, -59, -1.65]], 0.9, 257);
  footing([[56.5, -54, -1.6], [56.5, -61, -1.7]], 0.9, 263);

  // ---- The abbot's lodging ----
  wall([35, -62.5], [30, -71.3], 1, [[0, -1.1], [1, 0.7], [2, 0.6], [3, 0.3], [4, 0.4], [5, 0], [6, 0], [7, 0.7], [8, 0.7], [9, 0.2], [10.1, -0.5]], foot = -2.8, seed = 269);
  wall([30, -71.3], [50, -82], 1,
    [[0, -0.3], [1, 0.1], [2, -0.3], [2.1, -0.75], [3.3, -0.8], [3.4, -1.2], [4.6, -1.2], [4.7, -0.5], [6, -0.1], [7, -1], [9, -1], [11, -0.8], [12, -1], [13, 0], [14, 1.6], [15, 2.4], [15.8, 2.9],
     [16.7, 3.25], [17.5, 3], [18.2, 2.9], [19, 2.3], [20, 1.1], [21, -0.6], [22.7, -0.3]],
    [[16.6, -1, 1.6, 3.6, 1.15, 0.22]], foot = -2.8, seed = 271);
  for (s = [14.6, 18.6]) let (p = [30, -71.3] + s * [20, -10.7] / 22.68 + 0.52 * [10.7, 20] / 22.68) shaft(p, 0.16, 0.2, 1.7);   // where ribs began, inside
  footing([[36.5, -65, -1.5], [37, -69, -1.5]], 0.9, 277);
  footing([[41, -67, -1.5], [51, -72, -1.6]], 0.9, 281);

  // ---- The drain, lined with stone, that carried water past the latrine and under these buildings ----
  // The ground can't be cut so narrowly, so the water is drawn just above it, and its walls a little too high.
  drain([7, -59.9, -1.72], [28, -60, -1.68], 0.28, 0.14, 401);
  drain([51.4, -61, -1.42], [56.9, -68, -1.76], 0.14, 0.1, 431);
}

// A length of drain between two points of [x, y, height of the water], and how far its walls on the left and the right rise above that
module drain(from, to, left, right, seed) {
  long = norm([to[0] - from[0], to[1] - from[1]]);
  n = round(long / 0.8);
  r = rands(-1, 1, 2 * n, seed);
  translate([from[0], from[1], 0]) rotate(atan2(to[1] - from[1], to[0] - from[0])) {
    for (k = [0 : n - 1], s = [0, 1]) let (top = from[2] + (to[2] - from[2]) * (k + 0.5) / n + (s == 0 ? left : right) + r[k + s * n] * 0.05)
      material(k % 4 == 1 ? CORE : "stained-grey-stone") translate([k * long / n, s == 0 ? 0.38 : -0.88, top - 1.1]) cube([long / n - 0.02, 0.5, 1.1]);
    material("still-water") rotate([90, 0, 0]) linear_extrude(0.8, center = true) polygon([[0, from[2] - 0.3], [long, to[2] - 0.3], [long, to[2]], [0, from[2]]]);
  }
}
