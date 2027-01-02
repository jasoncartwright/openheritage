// The east end of the church of Croxden Abbey, on the far side of the lane that runs through it. Lengths are in metres. x runs
// along the church from west to east, and y to the north. Heights are from 127 m above the sea, as in the rest of the abbey, and
// the grass here is about 1.9 m above that.
//
// The lines and heights are from the laser points of 2022, and the curves of the foundations from OpenStreetMap. The altar and
// the coffins are from photographs, and their places are worked out from where the photographers stood.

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
translate([-14, -12, -1.9]) {   // zero is in the middle of this end, on the grass

  // ---- Beyond the lane: the pier of the north-east chapels ----
  wall([16, 17.3], [19.6, 20.9], 1.7, [[0, 5], [0.5, 7.4], [1.1, 8.4], [2.6, 8.5], [4, 8.2], [4.7, 7.7], [5.1, 5.5]], foot = 1, seed = 29, rough = 0.22,
    blind = [[2.1, 3.9, 2.5, 4, 2.1]], s = -1);                                         // the blind arch faces the coffins
  for (p = [[15.7, 17.9], [16.5, 17], [16.85, 16.95], [17.1, 17.2]]) shaft(p, 0.17, 1.9, 6.1);
  translate([16, 17.3]) rotate(45) material(TRIM) {
    translate([0.9, -0.98, 3.72]) cube([4.1, 0.2, 0.18]);                                 // a string of stone under it
    translate([0, -1, 6.05]) cube([0.85, 0.3, 0.16]);                                     // the capital on its left, and the corbel on its right
    translate([3.72, -0.85, 5.6]) cylinder(r1 = 0.06, r2 = 0.24, h = 0.5, $fn = 10);
    translate([3.45, -1.05, 6.1]) cube([0.55, 0.3, 0.14]);
  }

  // ---- Foundations in the grass ----
  footing([[-15, 19, 2.2], [-6, 19.1, 2.15]], 1, 31);                                 // the north side of the nave
  footing([[-0.3, 20, 2.05], [-0.3, 27.2, 2.5], [11.3, 27, 2.4]], 1.3, 37);              // the north transept
  lump([8.7, 23.2, 1.9], [2.2, 2.6, 0.45], 41);
  lump([-8.3, 14.7, 1.65], [1.6, 1.2, 0.3], 43);
  footing([[19.5, 19.6, 2.3], [21.5, 20, 2.15], [23, 18.6, 2.1], [23.4, 16.9, 2.1], [25.8, 16.6, 2.08], [27.6, 14.1, 1.92], [27.2, 11.6, 1.9], // the east end, with its
    [29, 9.7, 1.72], [29.3, 7.1, 1.65], [27, 5.5, 1.65], [27.8, 3.3, 1.47], [26, 0.8, 1.42], [23.5, 0.7, 1.4], [22.7, -1.2, 1.4]], 1.1, 47); // ring of chapels
  footing([[17.4, 4, 1.8], [20, 4.8, 1.78], [21.6, 7.7, 1.84], [20.8, 10.9, 1.9], [19.2, 12.4, 1.95], [16.9, 12.9, 1.97]], 1, 53);
  material("worn-grey-stone") translate([14.6, 7.3, 1]) { cube([1.2, 2.6, 1.15]); translate([-0.3, -0.25, 0]) cube([1.8, 3.1, 0.9]); }  // the high altar

  // The stone coffins lie side by side, all pointing along the church: [x, y, angle, length, height of the grass]
  for (c = [[27, 7.5, 175, 2.15, 1.74], [26.3, 8.8, 175, 1.95, 1.82], [24.1, 8.2, 168, 1.9, 1.83], [26.4, 10.7, 175, 1.9, 1.86]])
    translate([c[0], c[1], c[4] - 0.12]) rotate(c[2]) material("lichened-sandstone") difference() {
      linear_extrude(c[1] == 7.5 ? 0.6 : 0.44) polygon([[-c[3] / 2, -0.4], [c[3] / 2, -0.31], [c[3] / 2, 0.31], [-c[3] / 2, 0.4]]);
      translate([0, 0, 0.17]) linear_extrude(1) polygon([[-c[3] / 2 + 0.12, -0.28], [c[3] / 2 - 0.12, -0.2], [c[3] / 2 - 0.12, 0.2], [-c[3] / 2 + 0.12, 0.28]]);
      if (c[1] == 10.7) translate([-c[3] / 2 - 0.1, -0.25, 0.28]) rotate([0, 12, 0]) cube([0.5, 1, 1]);        // the broken end of the last one
    }
  translate([25.35, 7.95, 1.8]) rotate(172) material("lichened-sandstone") rough_stone([0.95, 0.3, 0.24], 59, taper = 0.1, slope = 0.05);

  // ---- The fence that keeps the field off the lane, and the board about the high altar ----
  fence([[-23, 26, 2.4], [-9, 14.6, 1.8], [0, 9, 1.75], [15, -0.3, 1.25], [29.5, -8.7, 0.95]]);
  translate([13, 3.6, 1.4]) rotate(-10) {
    material("black-iron") for (x = [-0.3, 0.3]) translate([x, 0, 0]) cylinder(r = 0.03, h = 1, $fn = 6);
    material("white-paint") translate([0, 0, 1]) rotate([35, 0, 0]) cube([0.9, 0.6, 0.04], center = true);
  }
}

// Thin iron posts with wires, along points of [x, y, ground]
module fence(path) for (i = [0 : len(path) - 2]) {
  a = path[i]; b = path[i + 1];
  n = round(norm(b - a) / 2.6);
  material("black-iron") {
    for (k = [0 : n - 1]) let (p = a + (b - a) * k / n) translate(p - [0.03, 0.03, 0.5]) cube([0.06, 0.06, 1.7]);
    for (z = [0.3, 0.6, 0.9, 1.15]) bar(a + [0, 0, z], b + [0, 0, z], 0.012);
  }
}
